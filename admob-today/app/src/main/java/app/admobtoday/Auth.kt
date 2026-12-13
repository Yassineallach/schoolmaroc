package app.admobtoday

import android.content.Context
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.AuthorizationResult
import com.google.android.gms.auth.api.identity.ClearTokenRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.Scope
import kotlinx.coroutines.tasks.await

/**
 * OAuth via Google Play services. The first call shows the consent screen (via the
 * result's pendingIntent); after that, calls from the background return a token silently.
 *
 * Play services caches the token and keeps returning it even after it expires (about 1 hour),
 * so a token the API rejects must be removed with [clearToken] before asking again.
 */
object Auth {
    private val ADMOB_READONLY = Scope("https://www.googleapis.com/auth/admob.readonly")

    private val request: AuthorizationRequest =
        AuthorizationRequest.builder().setRequestedScopes(listOf(ADMOB_READONLY)).build()

    suspend fun authorize(context: Context): AuthorizationResult =
        Identity.getAuthorizationClient(context).authorize(request).await()

    suspend fun clearToken(context: Context, token: String) {
        runCatching {
            Identity.getAuthorizationClient(context)
                .clearToken(ClearTokenRequest.builder().setToken(token).build())
                .await()
        }
    }
}
