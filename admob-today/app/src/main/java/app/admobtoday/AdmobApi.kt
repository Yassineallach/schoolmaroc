package app.admobtoday

import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.LocalDate
import java.time.ZoneId

/** Thin client for the AdMob API v1 (https://developers.google.com/admob/api). */
object AdmobApi {
    private const val BASE = "https://admob.googleapis.com/v1"

    data class Account(val name: String, val publisherId: String, val currency: String, val timeZone: String)

    data class Earnings(
        val micros: Long,
        val currency: String,
        val impressions: Long,
        val clicks: Long,
        val date: LocalDate,
        val fetchedAt: Long = System.currentTimeMillis(),
    ) {
        val amount: Double get() = micros / 1_000_000.0
    }

    /** The access token was rejected; the user needs to connect again. */
    class AuthException(message: String) : IOException(message)

    fun firstAccount(token: String): Account {
        val json = JSONObject(request("$BASE/accounts", token))
        val accounts = json.optJSONArray("account")
            ?: throw IOException("No AdMob account found for this Google account")
        val a = accounts.getJSONObject(0)
        return Account(
            name = a.getString("name"),
            publisherId = a.optString("publisherId"),
            currency = a.optString("currencyCode", "USD"),
            timeZone = a.optString("reportingTimeZone", ZoneId.systemDefault().id),
        )
    }

    /** Estimated earnings, impressions and clicks for "today" in the account's reporting time zone. */
    fun today(token: String, account: Account): Earnings {
        val zone = runCatching { ZoneId.of(account.timeZone) }.getOrDefault(ZoneId.systemDefault())
        val today = LocalDate.now(zone)
        val date = JSONObject()
            .put("year", today.year).put("month", today.monthValue).put("day", today.dayOfMonth)
        val body = JSONObject().put(
            "reportSpec", JSONObject()
                .put("dateRange", JSONObject().put("startDate", date).put("endDate", date))
                .put("metrics", JSONArray(listOf("ESTIMATED_EARNINGS", "IMPRESSIONS", "CLICKS")))
                .put("localizationSettings", JSONObject().put("currencyCode", account.currency))
        )
        val response = request("$BASE/${account.name}/networkReport:generate", token, body.toString())

        // The response is a JSON array: [ {header}, {row}..., {footer} ]. With no dimensions there is at most one row.
        var micros = 0L
        var impressions = 0L
        var clicks = 0L
        val parts = JSONArray(response)
        for (i in 0 until parts.length()) {
            val row = parts.getJSONObject(i).optJSONObject("row") ?: continue
            val m = row.optJSONObject("metricValues") ?: continue
            micros += m.optJSONObject("ESTIMATED_EARNINGS")?.optString("microsValue")?.toLongOrNull() ?: 0
            impressions += m.optJSONObject("IMPRESSIONS")?.optString("integerValue")?.toLongOrNull() ?: 0
            clicks += m.optJSONObject("CLICKS")?.optString("integerValue")?.toLongOrNull() ?: 0
        }
        return Earnings(micros, account.currency, impressions, clicks, today)
    }

    private fun request(url: String, token: String, postBody: String? = null): String {
        val conn = URL(url).openConnection() as HttpURLConnection
        try {
            conn.connectTimeout = 15_000
            conn.readTimeout = 30_000
            conn.setRequestProperty("Authorization", "Bearer $token")
            conn.setRequestProperty("Accept", "application/json")
            if (postBody != null) {
                conn.requestMethod = "POST"
                conn.doOutput = true
                conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
                conn.outputStream.use { it.write(postBody.toByteArray()) }
            }
            val code = conn.responseCode
            if (code == 401) throw AuthException("Google rejected the access token (401)")
            if (code !in 200..299) {
                val err = conn.errorStream?.bufferedReader()?.use { it.readText() }.orEmpty()
                val msg = runCatching { JSONObject(err).getJSONObject("error").getString("message") }
                    .getOrDefault("HTTP $code")
                throw IOException("AdMob API: $msg")
            }
            return conn.inputStream.bufferedReader().use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }
}
