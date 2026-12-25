package de.wachbuch.wachbuch_mobile

import android.app.Activity
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.annotation.RequiresApi
import androidx.core.content.edit
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.GeneralSecurityException
import java.security.InvalidAlgorithmParameterException
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Chat-Schlüssel hinter Fingerabdruck oder Gesicht (ADR-0005). Der Keystore gibt den AES-Schlüssel
 * nur für einen einzigen Vorgang nach starker Biometrie frei und verwirft ihn, sobald sich die
 * hinterlegten Fingerabdrücke ändern. Gegenstück: `lib/security/chat_biometrics.dart`.
 *
 * Erst ab Android 11: Vorher lässt sich starke Biometrie nicht verlässlich verlangen.
 */
object ChatBiometrics {
    private const val CHANNEL = "de.katschko.staffeta/biometrics"
    private const val KEYSTORE = "AndroidKeyStore"
    private const val ALIAS = "staffeta_chat_biometrics"
    private const val PREFS = "staffeta_chat_biometrics"
    private const val IV = "iv"
    private const val SECRET = "secret"

    private var asking = false

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "clear") {
                clear(activity)
                return@setMethodCallHandler result.success(null)
            }
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                return@setMethodCallHandler when (call.method) {
                    "available", "enabled" -> result.success(false)
                    else -> result.error("unavailable", null, null)
                }
            }
            when (call.method) {
                "available" -> result.success(available(activity))
                "enabled" -> result.success(available(activity) && decryptCipher(activity) != null)
                "save" -> save(activity, call, result)
                "read" -> read(activity, call, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun keyStore() = KeyStore.getInstance(KEYSTORE).apply { load(null) }

    private fun clear(context: Context) {
        prefs(context).edit(commit = true) { clear() }
        try {
            keyStore().deleteEntry(ALIAS)
        } catch (_: GeneralSecurityException) {
            // Ohne das Gespeicherte ist der Schlüssel wertlos.
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun available(context: Context) =
        context.getSystemService(BiometricManager::class.java)
            ?.canAuthenticate(BIOMETRIC_STRONG) == BiometricManager.BIOMETRIC_SUCCESS

    @RequiresApi(Build.VERSION_CODES.R)
    private fun newKey(): SecretKey {
        val spec = KeyGenParameterSpec.Builder(
            ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setKeySize(256)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setUserAuthenticationRequired(true)
            // 0 Sekunden: Jede Nutzung braucht eine eigene Abfrage.
            .setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
            .setInvalidatedByBiometricEnrollment(true)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE)
            .apply { init(spec) }
            .generateKey()
    }

    private fun cipher() = Cipher.getInstance("AES/GCM/NoPadding")

    /** `null` und alles gelöscht, wenn nichts da oder der Schlüssel ungültig geworden ist. */
    private fun decryptCipher(context: Context): Cipher? {
        val iv = prefs(context).getString(IV, null) ?: return null
        return try {
            val key = keyStore().getKey(ALIAS, null) ?: throw GeneralSecurityException()
            cipher().apply {
                init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, Base64.decode(iv, Base64.NO_WRAP)))
            }
        } catch (_: GeneralSecurityException) {
            clear(context)
            null
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun save(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        val secret = call.argument<String>("secret")
            ?: return result.error("failed", null, null)
        if (asking) return result.error("failed", null, null)
        clear(activity)
        val cipher = try {
            cipher().apply { init(Cipher.ENCRYPT_MODE, newKey()) }
        } catch (_: InvalidAlgorithmParameterException) {
            // Keine Biometrie eingerichtet.
            return result.error("unavailable", null, null)
        } catch (_: GeneralSecurityException) {
            clear(activity)
            return result.error("failed", null, null)
        }
        ask(activity, call, cipher, result) { unlocked ->
            val encrypted = unlocked.doFinal(secret.toByteArray())
            prefs(activity).edit(commit = true) {
                putString(IV, Base64.encodeToString(unlocked.iv, Base64.NO_WRAP))
                putString(SECRET, Base64.encodeToString(encrypted, Base64.NO_WRAP))
            }
            null
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun read(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        if (asking) return result.error("failed", null, null)
        val secret = prefs(activity).getString(SECRET, null)
        val cipher = decryptCipher(activity)
        if (secret == null || cipher == null) return result.error("invalidated", null, null)
        ask(activity, call, cipher, result) { unlocked ->
            String(unlocked.doFinal(Base64.decode(secret, Base64.NO_WRAP)))
        }
    }

    /** Fragt die Biometrie ab; danach hat der Keystore [cipher] für [use] freigegeben. */
    @RequiresApi(Build.VERSION_CODES.R)
    private fun ask(
        activity: Activity,
        call: MethodCall,
        cipher: Cipher,
        result: MethodChannel.Result,
        use: (Cipher) -> String?,
    ) {
        fun finish(answer: () -> Unit) {
            if (!asking) return
            asking = false
            answer()
        }
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(auth: BiometricPrompt.AuthenticationResult) = finish {
                try {
                    result.success(use(cipher))
                } catch (_: GeneralSecurityException) {
                    clear(activity)
                    result.error("failed", null, null)
                }
            }

            override fun onAuthenticationError(code: Int, message: CharSequence?) = finish {
                result.error(problem(code), null, null)
            }
        }
        asking = true
        BiometricPrompt.Builder(activity)
            .setTitle(call.argument<String>("title") ?: "Staffeta")
            .setAllowedAuthenticators(BIOMETRIC_STRONG)
            .setNegativeButton(call.argument<String>("cancel") ?: "OK", activity.mainExecutor) { _, _ ->
                finish { result.error("cancelled", null, null) }
            }
            .build()
            .authenticate(
                BiometricPrompt.CryptoObject(cipher),
                CancellationSignal(),
                activity.mainExecutor,
                callback,
            )
    }

    private fun problem(code: Int) = when (code) {
        BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED,
        BiometricPrompt.BIOMETRIC_ERROR_CANCELED,
        BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT,
        -> "cancelled"
        BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
        BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT,
        -> "lockedOut"
        BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS,
        BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT,
        BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE,
        -> "unavailable"
        else -> "failed"
    }
}
