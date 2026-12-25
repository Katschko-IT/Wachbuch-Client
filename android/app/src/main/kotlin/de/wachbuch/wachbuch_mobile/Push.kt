package de.wachbuch.wachbuch_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.edit
import com.google.android.gms.tasks.Tasks
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Push über Firebase Cloud Messaging, Gegenstück zu `mobile_push_service.dart`
 * (docs/PUSH.md).
 *
 * Firebase startet erst mit dem ersten `getToken`, also nach Anmeldung und
 * Zustimmung. Ohne die vier Werte im Build bleibt alles aus.
 */
object Push {
    private const val CHANNEL = "de.katschko.staffeta/push"
    private const val EXTRA_URL = "url"
    private const val MAX_URL_LENGTH = 200
    private const val PREFS = "staffeta_push_native"
    private const val STATE = "state"

    /** Noch nie ein Token geholt oder erfolgreich gelöscht. */
    private const val OFF = 0
    private const val ACTIVE = 1

    /** Abgemeldet, aber das Token ist bei Google noch nicht gelöscht (offline). */
    private const val DELETING = 2

    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null

    /** Dart hat die Startadresse abgeholt; ab dann gehen Tipps direkt an Dart. */
    private var started = false
    private var initialUrl: String? = null

    /** Letzter Wunsch von Dart: Token holen oder löschen (nur Haupt-Thread). */
    private var wanted = false

    /** Unterhaltung, die gerade offen ist; für sie wird nichts angezeigt. */
    @Volatile private var openConversation: String? = null

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        started = false
        initialUrl = null
        openConversation = null
        channel = MethodChannel(messenger, CHANNEL).also {
            it.setMethodCallHandler { call, result -> handle(app, call, result) }
        }
        // Offline abgemeldet: Löschen jetzt nachholen.
        if (state(app) == DELETING) deleteToken(app) {}
    }

    private fun handle(app: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getToken" -> getToken(app) { result.success(it) }
            "deleteToken" -> deleteToken(app) { result.success(null) }
            "getInitialNotificationUrl" -> {
                started = true
                result.success(initialUrl)
                initialUrl = null
            }
            "setOpenConversation" -> {
                openConversation = call.arguments as? String
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** `null`, wenn im Build einer der vier Werte fehlt. */
    internal fun messaging(app: Context): FirebaseMessaging? {
        if (BuildConfig.FIREBASE_PROJECT_ID.isEmpty() || BuildConfig.FIREBASE_APPLICATION_ID.isEmpty() ||
            BuildConfig.FIREBASE_API_KEY.isEmpty() || BuildConfig.FIREBASE_SENDER_ID.isEmpty()
        ) {
            return null
        }
        if (FirebaseApp.getApps(app).isEmpty()) {
            val options = FirebaseOptions.Builder()
                .setProjectId(BuildConfig.FIREBASE_PROJECT_ID)
                .setApplicationId(BuildConfig.FIREBASE_APPLICATION_ID)
                .setApiKey(BuildConfig.FIREBASE_API_KEY)
                .setGcmSenderId(BuildConfig.FIREBASE_SENDER_ID)
                .build()
            FirebaseApp.initializeApp(app, options)
        }
        return FirebaseMessaging.getInstance()
    }

    // Der Nachfolger register() liefert eine Installations-ID statt des Tokens,
    // an das das Relay sendet (`message.token`).
    @Suppress("DEPRECATION")
    private fun getToken(app: Context, done: (String?) -> Unit) {
        val messaging = messaging(app) ?: return done(null)
        wanted = true
        // Ein altes Token kennt womöglich noch der vorige Server: erst löschen.
        val cleaned = if (state(app) == DELETING) messaging.deleteToken() else Tasks.forResult(null)
        cleaned.onSuccessTask {
            // Inzwischen abgemeldet: Push nicht wieder einschalten.
            if (!wanted) return@onSuccessTask Tasks.forResult<String?>(null)
            createChannel(app)
            setState(app, ACTIVE)
            messaging.isAutoInitEnabled = true
            messaging.token
        }.addOnCompleteListener { task ->
            // Während der Anfrage abgemeldet: Token nicht mehr herausgeben.
            done(if (task.isSuccessful && state(app) == ACTIVE) task.result else null)
        }
    }

    @Suppress("DEPRECATION")
    private fun deleteToken(app: Context, done: () -> Unit) {
        wanted = false
        val messaging = if (state(app) == OFF) null else messaging(app)
        if (messaging == null) return done()
        setState(app, DELETING)
        messaging.isAutoInitEnabled = false
        messaging.deleteToken().addOnCompleteListener { task ->
            if (task.isSuccessful && state(app) == DELETING) setState(app, OFF)
            done()
        }
    }

    internal fun onNewToken(app: Context, token: String) {
        main.post { if (state(app) == ACTIVE) channel?.invokeMethod("onTokenRefresh", token) }
    }

    /**
     * Antippen einer Meldung. Die Activity ist exportiert, jede App kann hier
     * etwas mitgeben: Weitergereicht wird nur ein kurzer relativer Pfad, und
     * Dart öffnet damit nur Ziele aus `resolveRoute`.
     */
    fun onIntent(intent: Intent?) {
        if (intent == null) return
        // Aus „Letzte Apps“ kommt der alte Intent noch einmal.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val url = try {
            safeUrl(intent.getStringExtra(EXTRA_URL)).also { intent.removeExtra(EXTRA_URL) }
        } catch (_: RuntimeException) {
            null // Fremde, nicht lesbare Extras.
        } ?: return
        if (started) channel?.invokeMethod("onNotificationUrl", url) else initialUrl = url
    }

    private fun safeUrl(url: String?): String? =
        url?.takeIf { it.length <= MAX_URL_LENGTH && it.startsWith("/") && !it.startsWith("//") }

    /** Meldung bei geöffneter App; im Hintergrund zeigt Firebase sie selbst an. */
    internal fun show(app: Context, message: RemoteMessage) {
        if (state(app) != ACTIVE) return
        val url = safeUrl(message.data[EXTRA_URL])
        if (url != null && url == openConversation) return
        // Chat: nie Text vom Server übernehmen, damit kein Inhalt erscheint.
        val chat = url?.startsWith("/chat/") == true
        val title = if (chat) app.getString(R.string.push_chat_title) else message.notification?.title
        val body = if (chat) app.getString(R.string.push_chat_body) else message.notification?.body
        if (title.isNullOrBlank()) return

        val intent = Intent(app, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(EXTRA_URL, url)
        val tap = PendingIntent.getActivity(
            app,
            url.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        createChannel(app)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(app, app.getString(R.string.push_channel_id))
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(app).setDefaults(Notification.DEFAULT_ALL).setPriority(Notification.PRIORITY_HIGH)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        // Je Ziel höchstens eine Meldung.
        app.getSystemService(NotificationManager::class.java).notify(url, 0, notification)
    }

    private fun createChannel(app: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            app.getString(R.string.push_channel_id),
            app.getString(R.string.push_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        )
        channel.description = app.getString(R.string.push_channel_description)
        app.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    private fun prefs(app: Context) = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun state(app: Context): Int = prefs(app).getInt(STATE, OFF)

    private fun setState(app: Context, value: Int) = prefs(app).edit { putInt(STATE, value) }
}

/** Nicht exportiert; nur Firebase liefert hier Nachrichten und neue Token ab. */
class PushMessagingService : FirebaseMessagingService() {
    override fun onCreate() {
        super.onCreate()
        // Der Dienst kann ohne geöffnete App starten.
        Push.messaging(applicationContext)
    }

    override fun onMessageReceived(message: RemoteMessage) = Push.show(applicationContext, message)

    @Deprecated("Deprecated in Java")
    override fun onNewToken(token: String) = Push.onNewToken(applicationContext, token)
}
