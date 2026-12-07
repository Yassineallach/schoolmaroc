package app.admobtoday

import android.Manifest
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.isVisible
import androidx.lifecycle.lifecycleScope
import app.admobtoday.databinding.ActivityMainBinding
import com.google.android.gms.auth.api.identity.Identity
import kotlinx.coroutines.launch
import java.text.DateFormat
import java.text.NumberFormat
import java.util.Date

class MainActivity : AppCompatActivity() {
    private lateinit var b: ActivityMainBinding
    private lateinit var prefs: Prefs

    private val prefListener = SharedPreferences.OnSharedPreferenceChangeListener { _, _ -> render() }

    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { }

    private val consent =
        registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { res ->
            val result = runCatching {
                Identity.getAuthorizationClient(this).getAuthorizationResultFromIntent(res.data)
            }.getOrNull()
            if (result?.accessToken != null) onConnected() else {
                prefs.lastError = "AdMob access was not granted."
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        b = ActivityMainBinding.inflate(layoutInflater)
        setContentView(b.root)
        prefs = Prefs(this)
        Notifier.ensureChannel(this)

        b.connect.setOnClickListener { connect() }
        b.refresh.setOnClickListener { RefreshWorker.refreshNow(this) }

        b.interval.check(
            when (prefs.intervalMinutes) { 30 -> R.id.i30; 60 -> R.id.i60; else -> R.id.i15 }
        )
        b.interval.addOnButtonCheckedListener { _, id, checked ->
            if (!checked) return@addOnButtonCheckedListener
            prefs.intervalMinutes = when (id) { R.id.i30 -> 30; R.id.i60 -> 60; else -> 15 }
            if (prefs.enabled) RefreshWorker.schedule(this, prefs.intervalMinutes)
        }

        b.enabled.setOnCheckedChangeListener { button, checked ->
            if (!button.isPressed) return@setOnCheckedChangeListener
            if (checked) connect() else {
                prefs.enabled = false
                RefreshWorker.stop(this)
            }
        }
        render()
    }

    override fun onStart() {
        super.onStart()
        getSharedPreferences("prefs", MODE_PRIVATE).registerOnSharedPreferenceChangeListener(prefListener)
        render()
    }

    override fun onStop() {
        getSharedPreferences("prefs", MODE_PRIVATE).unregisterOnSharedPreferenceChangeListener(prefListener)
        super.onStop()
    }

    private fun connect() {
        if (Build.VERSION.SDK_INT >= 33) notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
        lifecycleScope.launch {
            try {
                val result = Auth.authorize(this@MainActivity)
                val pending = result.pendingIntent
                if (result.hasResolution() && pending != null) {
                    consent.launch(IntentSenderRequest.Builder(pending.intentSender).build())
                } else {
                    onConnected()
                }
            } catch (e: Exception) {
                prefs.lastError = "Sign-in failed: ${e.message}. Check the OAuth client setup in the README."
                render()
            }
        }
    }

    private fun onConnected() {
        prefs.enabled = true
        prefs.lastError = null
        RefreshWorker.schedule(this, prefs.intervalMinutes)
        RefreshWorker.refreshNow(this)
        render()
    }

    private fun render() {
        val e = prefs.lastEarnings
        b.amount.text = e?.let { Notifier.formatMoney(it.amount, it.currency) } ?: "—"
        b.details.text = e?.let {
            val n = NumberFormat.getIntegerInstance()
            "${n.format(it.impressions)} impressions · ${n.format(it.clicks)} clicks\nUpdated " +
                DateFormat.getDateTimeInstance(DateFormat.SHORT, DateFormat.SHORT).format(Date(it.fetchedAt))
        } ?: if (prefs.enabled) "Loading…" else "Connect your AdMob account to start."
        b.error.text = prefs.lastError
        b.error.isVisible = prefs.lastError != null
        b.enabled.isChecked = prefs.enabled
        b.connect.text = if (prefs.enabled) "Reconnect / switch account" else "Connect AdMob account"
    }
}
