package app.admobtoday

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Handles the notification's "Refresh" button. */
class RefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        RefreshWorker.refreshNow(context)
    }
}
