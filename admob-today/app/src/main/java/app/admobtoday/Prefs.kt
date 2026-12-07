package app.admobtoday

import android.content.Context
import java.time.LocalDate

class Prefs(context: Context) {
    private val sp = context.getSharedPreferences("prefs", Context.MODE_PRIVATE)

    var enabled: Boolean
        get() = sp.getBoolean("enabled", false)
        set(v) = sp.edit().putBoolean("enabled", v).apply()

    var intervalMinutes: Int
        get() = sp.getInt("interval", 15)
        set(v) = sp.edit().putInt("interval", v).apply()

    var lastError: String?
        get() = sp.getString("error", null)
        set(v) = sp.edit().putString("error", v).apply()

    var lastEarnings: AdmobApi.Earnings?
        get() {
            if (!sp.contains("micros")) return null
            return AdmobApi.Earnings(
                micros = sp.getLong("micros", 0),
                currency = sp.getString("currency", "USD")!!,
                impressions = sp.getLong("impressions", 0),
                clicks = sp.getLong("clicks", 0),
                date = LocalDate.parse(sp.getString("date", LocalDate.now().toString())),
                fetchedAt = sp.getLong("fetchedAt", 0),
            )
        }
        set(e) {
            if (e == null) { sp.edit().remove("micros").apply(); return }
            sp.edit()
                .putLong("micros", e.micros).putString("currency", e.currency)
                .putLong("impressions", e.impressions).putLong("clicks", e.clicks)
                .putString("date", e.date.toString()).putLong("fetchedAt", e.fetchedAt)
                .apply()
        }
}
