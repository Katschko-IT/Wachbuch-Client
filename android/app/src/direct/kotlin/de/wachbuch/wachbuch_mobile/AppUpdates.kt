package de.wachbuch.wachbuch_mobile

import android.app.Activity
import android.app.Application
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Selbst-Update der Variante „direct“: APK laden, SHA-256, Paket, Version und
 * Signatur prüfen, an den PackageInstaller übergeben. Läuft nur nach Antippen
 * von „Aktualisieren“; Android fragt vor der Installation selbst noch einmal.
 */
object AppUpdates {
    private const val CHANNEL = "de.katschko.staffeta/update"
    private const val HOST = "app.katschko.de"
    private const val PATH_PREFIX = "/download/staffeta/"
    private const val MAX_APK_BYTES = 150L * 1024 * 1024
    private const val TIMEOUT_MS = 20_000

    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null

    /** Zählt Versuche. Ein Abbruch erhöht den Wert, ältere Arbeit endet dann still. */
    @Volatile private var attempt = 0

    @Volatile private var sessionId = -1

    /** Nur im Hauptthread: Ist die App gerade im Vordergrund? */
    private var foreground = false

    /** Rückfrage von Android, die kam, während die App im Hintergrund war. */
    private var waitingPrompt: Intent? = null
    private var watching = false

    /** Trägt den Fehlercode, den die Dart-Seite übersetzt. */
    private class UpdateFailure(val code: String) : IOException(code)

    private class Cancelled : RuntimeException()

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        watchForeground(app)
        channel = MethodChannel(messenger, CHANNEL).also {
            it.setMethodCallHandler { call, result -> handle(app, context, call, result) }
        }
    }

    /**
     * Ab Android 10 darf eine App aus dem Hintergrund keine Activity öffnen; das
     * System verwirft den Start ohne Fehler. Endet der Download, während jemand
     * eine andere App benutzt, folgt die Rückfrage deshalb erst bei der Rückkehr.
     */
    private fun watchForeground(app: Context) {
        if (watching || app !is Application) return
        watching = true
        app.registerActivityLifecycleCallbacks(object : Application.ActivityLifecycleCallbacks {
            override fun onActivityResumed(activity: Activity) {
                foreground = true
                val prompt = waitingPrompt ?: return
                waitingPrompt = null
                showPrompt(activity, prompt)
            }

            override fun onActivityPaused(activity: Activity) {
                foreground = false
            }

            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
            override fun onActivityStarted(activity: Activity) = Unit
            override fun onActivityStopped(activity: Activity) = Unit
            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
            override fun onActivityDestroyed(activity: Activity) = Unit
        })
    }

    private fun handle(app: Context, activity: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canInstall" -> result.success(canInstall(app))
            "openInstallSettings" -> result.success(openInstallSettings(activity))
            "install" -> {
                val url = call.argument<String>("apk").orEmpty()
                val sha256 = call.argument<String>("sha256").orEmpty()
                val cert = call.argument<String>("certSha256").orEmpty()
                cancel(app)
                val current = ++attempt
                worker.execute { run(app, current, url, sha256, cert) }
                result.success(null)
            }
            "cancel" -> {
                cancel(app)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun canInstall(app: Context): Boolean =
        // Vor Android 8 gibt es kein Recht je App; der Installer weist dort selbst hin.
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || app.packageManager.canRequestPackageInstalls()

    private fun openInstallSettings(activity: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val uri = android.net.Uri.fromParts("package", activity.packageName, null)
        return try {
            activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, uri))
            true
        } catch (_: RuntimeException) {
            false
        }
    }

    private fun cancel(app: Context) {
        attempt++
        val id = sessionId
        sessionId = -1
        waitingPrompt = null
        if (id >= 0) abandon(app, id)
    }

    private fun abandon(app: Context, id: Int) {
        try {
            app.packageManager.packageInstaller.abandonSession(id)
        } catch (_: RuntimeException) {
            // Sitzung gibt es nicht mehr.
        }
    }

    private fun emit(state: String, extra: Map<String, Any?> = emptyMap()) {
        main.post { channel?.invokeMethod("onState", mapOf("state" to state) + extra) }
    }

    private fun run(app: Context, current: Int, url: String, sha256: String, cert: String) {
        val dir = File(app.cacheDir, "updates")
        val file = File(dir, "staffeta-update.apk")
        try {
            dir.mkdirs()
            dir.listFiles()?.forEach { it.delete() }
            download(current, url, file)
            emit("verifying")
            verify(app, file, sha256, cert)
            commit(app, current, file)
        } catch (_: Cancelled) {
            // Die Oberfläche hat selbst abgebrochen und ist schon zurückgesetzt.
        } catch (error: UpdateFailure) {
            if (current == attempt) emit("error", mapOf("code" to error.code))
        } catch (_: IOException) {
            if (current == attempt) emit("error", mapOf("code" to "network"))
        } catch (_: RuntimeException) {
            if (current == attempt) emit("error", mapOf("code" to "install"))
        } finally {
            // Die Sitzung hat ihre eigene Kopie.
            file.delete()
        }
    }

    private fun checkActive(current: Int) {
        if (current != attempt) throw Cancelled()
    }

    private fun download(current: Int, url: String, target: File) {
        val uri = try {
            URI(url)
        } catch (_: java.net.URISyntaxException) {
            throw UpdateFailure("address")
        }
        val path = uri.rawPath.orEmpty()
        val allowed = uri.scheme == "https" && uri.host == HOST && uri.port == -1 &&
            uri.rawUserInfo == null && path.startsWith(PATH_PREFIX) && !path.contains("..") && !path.contains('%')
        if (!allowed) throw UpdateFailure("address")

        val connection = uri.toURL().openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.instanceFollowRedirects = false
            connection.setRequestProperty("User-Agent", "Staffeta (Android)")
            if (connection.responseCode != HttpURLConnection.HTTP_OK) throw UpdateFailure("network")
            val total = connection.contentLengthLong
            if (total > MAX_APK_BYTES) throw UpdateFailure("size")
            var received = 0L
            var reported = -1L
            connection.inputStream.use { input ->
                target.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        checkActive(current)
                        val count = input.read(buffer)
                        if (count < 0) break
                        received += count
                        if (received > MAX_APK_BYTES) throw UpdateFailure("size")
                        output.write(buffer, 0, count)
                        // Höchstens eine Meldung je 512 KiB an die Oberfläche.
                        if (received / (512 * 1024) != reported) {
                            reported = received / (512 * 1024)
                            emit("downloading", mapOf("received" to received, "total" to total))
                        }
                    }
                }
            }
            if (total >= 0 && received != total) throw UpdateFailure("network")
        } finally {
            connection.disconnect()
        }
    }

    private fun verify(app: Context, file: File, sha256: String, cert: String) {
        if (!sha256Hex(file).equals(sha256, ignoreCase = true)) throw UpdateFailure("checksum")
        val packages = app.packageManager
        // getPackageArchiveInfo füllt signingInfo erst ab API 30.
        val archiveModern = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        val installedModern = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P
        val archive = packages.getPackageArchiveInfo(file.absolutePath, signatureFlag(archiveModern))
            ?: throw UpdateFailure("package")
        val installed = packages.getPackageInfo(app.packageName, signatureFlag(installedModern))
        if (archive.packageName != app.packageName) throw UpdateFailure("package")
        if (versionCode(archive) <= versionCode(installed)) throw UpdateFailure("version")
        val offered = certificates(archive, archiveModern)
        val own = certificates(installed, installedModern)
        // Im Zweifel ablehnen: ohne lesbares Zertifikat keine Installation.
        if (offered.isEmpty() || offered != own || cert.lowercase() !in offered) throw UpdateFailure("signature")
    }

    @Suppress("DEPRECATION")
    private fun signatureFlag(modern: Boolean): Int =
        if (modern && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }

    @Suppress("DEPRECATION")
    private fun certificates(info: PackageInfo, modern: Boolean): Set<String> {
        val signatures = if (modern && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            info.signatures
        }
        return signatures.orEmpty()
            .map { hex(MessageDigest.getInstance("SHA-256").digest(it.toByteArray())) }
            .toSet()
    }

    @Suppress("DEPRECATION")
    private fun versionCode(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()

    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return hex(digest.digest())
    }

    private fun hex(bytes: ByteArray): String =
        bytes.joinToString("") { (it.toInt() and 0xff).toString(16).padStart(2, '0') }

    private fun commit(app: Context, current: Int, file: File) {
        val installer = app.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(app.packageName)
        params.setSize(file.length())
        checkActive(current)
        val id = installer.createSession(params)
        var committed = false
        try {
            installer.openSession(id).use { session ->
                file.inputStream().use { input ->
                    session.openWrite("staffeta.apk", 0, file.length()).use { output ->
                        input.copyTo(output)
                        session.fsync(output)
                    }
                }
                // Erst bekannt machen, dann prüfen: So bricht cancel() die Sitzung sicher ab.
                sessionId = id
                checkActive(current)
                val intent = Intent(app, UpdateResultReceiver::class.java).setPackage(app.packageName)
                var flags = PendingIntent.FLAG_UPDATE_CURRENT
                // Veränderbar, weil Android Status und Rückfrage-Intent ergänzt.
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
                // Vor dem Commit melden, damit ein schnelles Ergebnis nicht überschrieben wird.
                emit("installing")
                session.commit(PendingIntent.getBroadcast(app, id, intent, flags).intentSender)
                committed = true
            }
        } finally {
            if (!committed) {
                if (sessionId == id) sessionId = -1
                abandon(app, id)
            }
        }
    }

    internal fun onResult(context: Context, intent: Intent) {
        val id = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
        // Späte Ergebnisse abgebrochener Sitzungen nicht mehr anzeigen.
        if (id != sessionId) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val prompt = confirmation(intent)
                when {
                    prompt == null -> promptFailed(context)
                    foreground -> showPrompt(context, prompt)
                    else -> waitingPrompt = prompt
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                sessionId = -1
                emit("idle")
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                sessionId = -1
                emit("error", mapOf("code" to "aborted"))
            }
            else -> {
                sessionId = -1
                emit("error", mapOf("code" to "install"))
            }
        }
    }

    private fun showPrompt(context: Context, prompt: Intent) {
        try {
            context.startActivity(prompt.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: RuntimeException) {
            promptFailed(context)
        }
    }

    private fun promptFailed(context: Context) {
        val id = sessionId
        sessionId = -1
        if (id >= 0) abandon(context, id)
        emit("error", mapOf("code" to "install"))
    }

    @Suppress("DEPRECATION")
    private fun confirmation(intent: Intent): Intent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_INTENT)
        }
}

/** Nicht exportiert; das System meldet hier das Ergebnis der Installationssitzung. */
class UpdateResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = AppUpdates.onResult(context, intent)
}
