package org.sharix.mobile.push

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.lang.ref.WeakReference

object SharixPushBridge {
    private const val channelName = "org.sharix.mobile/push"
    private const val preferencesName = "sharix_push"
    private const val tokenKey = "fcm_token"
    private const val payloadExtra = "sharix_push_payload"
    private const val permissionRequestCode = 9341

    private val main = Handler(Looper.getMainLooper())
    private var activityRef: WeakReference<Activity>? = null
    private var channel: MethodChannel? = null
    private var dartReady = false
    private var pendingOpenedPayload: Map<String, String>? = null

    fun attach(activity: Activity, messenger: BinaryMessenger) {
        activityRef = WeakReference(activity)
        val methodChannel = MethodChannel(messenger, channelName)
        channel = methodChannel
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> initialize(activity, call.arguments as? Map<*, *>, result)
                "clearBadge" -> result.success(null)
                else -> result.notImplemented()
            }
        }
        handleIntent(activity.intent)
    }

    fun detach(activity: Activity) {
        if (activityRef?.get() !== activity) return
        activityRef = null
        dartReady = false
        channel = null
    }

    private fun initialize(
        activity: Activity,
        arguments: Map<*, *>?,
        result: MethodChannel.Result,
    ) {
        dartReady = true
        ensureFirebase(activity.applicationContext, arguments?.get("firebase") as? Map<*, *>)
        createNotificationChannel(activity, "orders")
        requestNotificationPermission(activity)

        val initial = pendingOpenedPayload ?: payloadFromIntent(activity.intent)
        pendingOpenedPayload = null
        FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
            if (!task.isSuccessful) {
                channel?.invokeMethod(
                    "registrationError",
                    task.exception?.localizedMessage ?: "FCM token is unavailable.",
                )
                result.success(
                    mapOf(
                        "authorized" to notificationsAllowed(activity),
                        "initial_notification" to initial,
                    ),
                )
                return@addOnCompleteListener
            }
            val token = task.result
            saveToken(activity.applicationContext, token)
            result.success(
                mapOf(
                    "authorized" to notificationsAllowed(activity),
                    "token" to token,
                    "initial_notification" to initial,
                ),
            )
        }
    }

    private fun ensureFirebase(context: Context, config: Map<*, *>?) {
        if (FirebaseApp.getApps(context).isNotEmpty()) return
        val apiKey = config?.get("api_key")?.toString().orEmpty()
        val appId = config?.get("app_id")?.toString().orEmpty()
        val senderId = config?.get("messaging_sender_id")?.toString().orEmpty()
        val projectId = config?.get("project_id")?.toString().orEmpty()
        if (apiKey.isBlank() || appId.isBlank() || senderId.isBlank() || projectId.isBlank()) return

        val builder = FirebaseOptions.Builder()
            .setApiKey(apiKey)
            .setApplicationId(appId)
            .setGcmSenderId(senderId)
            .setProjectId(projectId)
        val storageBucket = config?.get("storage_bucket")?.toString().orEmpty()
        if (storageBucket.isNotBlank()) builder.setStorageBucket(storageBucket)
        FirebaseApp.initializeApp(context, builder.build())
    }

    private fun requestNotificationPermission(activity: Activity) {
        if (Build.VERSION.SDK_INT >= 33 &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            activity.requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                permissionRequestCode,
            )
        }
    }

    private fun notificationsAllowed(context: Context): Boolean =
        NotificationManagerCompat.from(context).areNotificationsEnabled()

    fun onNewToken(context: Context, token: String) {
        saveToken(context, token)
        // Firebase calls onNewToken on a worker even when Flutter is attached.
        main.post {
            if (dartReady) channel?.invokeMethod("token", token)
        }
    }

    fun onMessage(context: Context, message: RemoteMessage) {
        // A notification+data message is displayed by FCM in the background.
        // In the foreground XMPP owns the offer overlay and attention setting.
        if (message.data["event"] == "order.offer") return
        val payload = message.data.toMutableMap()
        val notification = message.notification ?: return
        val channelId = notification.channelId?.takeIf { it.isNotBlank() } ?: "orders"
        createNotificationChannel(context, channelId)

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: return
        launchIntent.flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        launchIntent.putExtra(payloadExtra, JSONObject(payload as Map<*, *>).toString())
        val pendingIntent = PendingIntent.getActivity(
            context,
            payload.hashCode(),
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(context.applicationInfo.icon)
            .setContentTitle(notification.title ?: context.applicationInfo.loadLabel(context.packageManager))
            .setContentText(notification.body.orEmpty())
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
        NotificationManagerCompat.from(context).notify(payload.hashCode(), builder.build())
    }

    fun handleIntent(intent: Intent?) {
        val payload = payloadFromIntent(intent) ?: return
        intent?.removeExtra(payloadExtra)
        if (dartReady) {
            channel?.invokeMethod("notificationOpened", payload)
        } else {
            pendingOpenedPayload = payload
        }
    }

    private fun payloadFromIntent(intent: Intent?): Map<String, String>? {
        val json = intent?.getStringExtra(payloadExtra)
        if (!json.isNullOrBlank()) {
            val objectValue = JSONObject(json)
            return objectValue.keys().asSequence().associateWith { key -> objectValue.optString(key) }
        }
        val extras = intent?.extras ?: return null
        val payload = extras.keySet()
            .filterNot { key -> key.startsWith("google.") || key.startsWith("gcm.") || key == "from" }
            .mapNotNull { key -> extras.get(key)?.toString()?.let { key to it } }
            .toMap()
        return payload.takeIf { it.containsKey("deep_link") || it.containsKey("route") }
    }

    private fun createNotificationChannel(context: Context, channelId: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(channelId) != null) return
        manager.createNotificationChannel(
            NotificationChannel(channelId, "ShariX", NotificationManager.IMPORTANCE_HIGH),
        )
    }

    private fun saveToken(context: Context, token: String) {
        context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
            .edit()
            .putString(tokenKey, token)
            .apply()
    }
}
