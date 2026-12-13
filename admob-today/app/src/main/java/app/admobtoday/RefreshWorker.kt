package app.admobtoday

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException
import java.time.LocalDate
import java.util.concurrent.TimeUnit

class RefreshWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {

    override suspend fun doWork(): Result {
        val ctx = applicationContext
        val prefs = Prefs(ctx)
        if (!prefs.enabled) {
            Notifier.cancel(ctx)
            return Result.success()
        }
        return try {
            val earnings = fetchToday(ctx)
            if (earnings == null) {
                prefs.lastError = "Open the app and connect your AdMob account again."
                Notifier.showMessage(ctx, "AdMob Today", "Tap to reconnect your AdMob account")
                return Result.success()
            }
            prefs.lastEarnings = earnings
            prefs.lastError = null
            Notifier.showEarnings(ctx, earnings)
            Result.success()
        } catch (e: AdmobApi.AuthException) {
            prefs.lastError = e.message
            Notifier.showMessage(ctx, "AdMob Today", "Tap to reconnect your AdMob account")
            Result.success()
        } catch (e: Exception) {
            prefs.lastError = e.message ?: e.javaClass.simpleName
            // Keep showing the last known value (if it is still today's) with a warning.
            val last = prefs.lastEarnings
            if (last != null && last.date == LocalDate.now()) {
                Notifier.showEarnings(ctx, last, warning = "Couldn't update: ${prefs.lastError}")
            } else {
                Notifier.showMessage(ctx, "AdMob Today", "Couldn't update: ${prefs.lastError}")
            }
            if (e is IOException && runAttemptCount < 3) Result.retry() else Result.success()
        }
    }

    /**
     * Returns today's earnings, or null if the user has to grant access again in the app.
     * If the API rejects the cached token (expired), clears it and retries once with a fresh one.
     */
    private suspend fun fetchToday(ctx: Context): AdmobApi.Earnings? {
        repeat(2) { attempt ->
            val auth = Auth.authorize(ctx)
            val token = auth.accessToken
            if (auth.hasResolution() || token == null) return null
            try {
                return withContext(Dispatchers.IO) {
                    AdmobApi.today(token, AdmobApi.firstAccount(token))
                }
            } catch (e: AdmobApi.AuthException) {
                if (attempt == 1) throw e
                Auth.clearToken(ctx, token)
            }
        }
        return null
    }

    companion object {
        private const val PERIODIC = "admob-periodic"
        private const val NOW = "admob-now"
        private val network = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

        /** Starts (or restarts with a new interval) the periodic refresh. Android's minimum is 15 minutes. */
        fun schedule(ctx: Context, minutes: Int) {
            val req = PeriodicWorkRequestBuilder<RefreshWorker>(minutes.toLong().coerceAtLeast(15), TimeUnit.MINUTES)
                .setConstraints(network)
                .build()
            WorkManager.getInstance(ctx).enqueueUniquePeriodicWork(PERIODIC, ExistingPeriodicWorkPolicy.UPDATE, req)
        }

        fun refreshNow(ctx: Context) {
            val req = OneTimeWorkRequestBuilder<RefreshWorker>().setConstraints(network).build()
            WorkManager.getInstance(ctx).enqueueUniqueWork(NOW, ExistingWorkPolicy.REPLACE, req)
        }

        fun stop(ctx: Context) {
            WorkManager.getInstance(ctx).cancelUniqueWork(PERIODIC)
            WorkManager.getInstance(ctx).cancelUniqueWork(NOW)
            Notifier.cancel(ctx)
        }
    }
}
