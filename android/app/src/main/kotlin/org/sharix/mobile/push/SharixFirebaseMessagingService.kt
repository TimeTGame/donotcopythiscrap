package org.sharix.mobile.push

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class SharixFirebaseMessagingService : FirebaseMessagingService() {
    override fun onNewToken(token: String) {
        SharixPushBridge.onNewToken(applicationContext, token)
    }

    override fun onMessageReceived(message: RemoteMessage) {
        SharixPushBridge.onMessage(applicationContext, message)
    }
}
