package app.admobtoday

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import java.text.DateFormat
import java.text.NumberFormat
import java.util.Currency
import java.util.Date
import java.util.Locale

object Notifier {
    private const val CHANNEL = "earnings"
    private const val ID = 1

    private fun manager(ctx: Context) = ctx.getSystemService(NotificationManager::class.java)

    fun ensureChannel(ctx: Context) {
        // LOW = silent but still shows its icon in the status bar (MIN would hide it).
        val ch = NotificationChannel(CHANNEL, "Today's earnings", NotificationManager.IMPORTANCE_LOW).apply {
            description = "Live AdMob estimated earnings for today"
            setShowBadge(false)
        }
        manager(ctx).createNotificationChannel(ch)
    }

    fun cancel(ctx: Context) = manager(ctx).cancel(ID)

    fun formatMoney(amount: Double, currency: String): String =
        NumberFormat.getCurrencyInstance().apply {
            runCatching { this.currency = Currency.getInstance(currency) }
        }.format(amount)

    /** Short text that fits in a status-bar icon: 4.27, 42.7, 427, 1.2k, 12k ... */
    fun compact(amount: Double, currency: String): String {
        val number = when {
            amount < 10 -> String.format(Locale.US, "%.2f", amount)
            amount < 100 -> String.format(Locale.US, "%.1f", amount)
            amount < 1_000 -> String.format(Locale.US, "%.0f", amount)
            amount < 10_000 -> String.format(Locale.US, "%.1fk", amount / 1_000)
            amount < 1_000_000 -> String.format(Locale.US, "%.0fk", amount / 1_000)
            else -> String.format(Locale.US, "%.1fM", amount / 1_000_000)
        }
        val symbol = runCatching { Currency.getInstance(currency).getSymbol(Locale.getDefault()) }.getOrNull()
        return if (symbol != null && symbol.length == 1 && number.length <= 4) symbol + number else number
    }

    /** Draws [text] into a status-bar-sized bitmap so the amount itself is the status bar icon. */
    private fun textIcon(ctx: Context, text: String): Icon {
        val size = (24 * ctx.resources.displayMetrics.density).toInt().coerceAtLeast(24)
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            typeface = Typeface.create("sans-serif-condensed", Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            textSize = size * 0.75f
        }
        while (paint.measureText(text) > size * 0.98f && paint.textSize > 6f) paint.textSize -= 0.5f
        val fm = paint.fontMetrics
        Canvas(bmp).drawText(text, size / 2f, size / 2f - (fm.ascent + fm.descent) / 2f, paint)
        return Icon.createWithBitmap(bmp)
    }

    private fun openApp(ctx: Context) = PendingIntent.getActivity(
        ctx, 0, Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun refreshAction(ctx: Context): Notification.Action {
        val pi = PendingIntent.getBroadcast(
            ctx, 1, Intent(ctx, RefreshReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return Notification.Action.Builder(null, "Refresh", pi).build()
    }

    fun showEarnings(ctx: Context, e: AdmobApi.Earnings, warning: String? = null) {
        ensureChannel(ctx)
        val full = formatMoney(e.amount, e.currency)
        val time = DateFormat.getTimeInstance(DateFormat.SHORT).format(Date(e.fetchedAt))
        val details = buildString {
            append("${NumberFormat.getIntegerInstance().format(e.impressions)} impressions · ")
            append("${NumberFormat.getIntegerInstance().format(e.clicks)} clicks · updated $time")
            if (warning != null) append("\n⚠ $warning")
        }
        val b = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(textIcon(ctx, compact(e.amount, e.currency)))
            .setContentTitle("Today so far: $full")
            .setContentText(details)
            .setStyle(Notification.BigTextStyle().bigText(details))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .setContentIntent(openApp(ctx))
            .addAction(refreshAction(ctx))
        if (Build.VERSION.SDK_INT >= 36) {
            // Android 16 Live Update: shows the amount as a chip in the status bar when the system promotes it.
            b.setShortCriticalText(full)
            b.addExtras(Bundle().apply { putBoolean("android.requestPromotedOngoing", true) })
        }
        notify(ctx, b.build())
    }

    fun showMessage(ctx: Context, title: String, text: String) {
        ensureChannel(ctx)
        val n = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(R.drawable.ic_money)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openApp(ctx))
            .addAction(refreshAction(ctx))
            .build()
        notify(ctx, n)
    }

    private fun notify(ctx: Context, n: Notification) {
        if (!manager(ctx).areNotificationsEnabled()) return
        manager(ctx).notify(ID, n)
    }
}
