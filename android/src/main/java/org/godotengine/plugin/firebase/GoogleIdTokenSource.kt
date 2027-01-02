//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import android.app.Activity
import android.os.Handler
import android.os.Looper
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.Credential
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.ClearCredentialException
import androidx.credentials.exceptions.GetCredentialException
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import java.util.concurrent.Executor

/** The outcome of asking the user for a Google account. */
sealed interface GoogleIdTokenResult {
    /**
     * The user chose an account. [idToken] signs in to Firebase; [accountId] is the account's ID at
     * Google, which Firebase keeps as the uid of the user's `google.com` provider entry.
     */
    data class Token(
        val idToken: String,
        val accountId: String,
    ) : GoogleIdTokenResult

    /** No token: the user closed the account picker, the device has no account, or the request failed. */
    data class Failure(
        val error: Exception,
    ) : GoogleIdTokenResult
}

/**
 * Where [Authentication] gets Google ID tokens, and where it forgets the chosen account on sign-out.
 *
 * Call both methods on the main thread; both callbacks run on it, exactly once.
 * Tests replace this with a fake, so they need no account picker.
 */
interface GoogleIdTokenSource {
    fun requestIdToken(
        activity: Activity,
        webClientId: String,
        callback: (GoogleIdTokenResult) -> Unit,
    )

    fun clearCredentialState(
        activity: Activity,
        callback: (Exception?) -> Unit,
    )
}

/**
 * [GoogleIdTokenSource] backed by Credential Manager's "Sign in with Google" flow, which replaces
 * the GoogleSignInClient API that play-services-auth 22.0.0 removed.
 */
class CredentialManagerIdTokenSource : GoogleIdTokenSource {
    companion object {
        /** Reads the chosen account from the credential a "Sign in with Google" request returned. */
        fun idTokenFrom(credential: Credential): GoogleIdTokenResult {
            if (credential !is CustomCredential ||
                credential.type != GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
            ) {
                return GoogleIdTokenResult.Failure(
                    IllegalStateException("Unexpected credential type: ${credential.type}"),
                )
            }
            return try {
                val googleCredential = GoogleIdTokenCredential.createFrom(credential.data)
                GoogleIdTokenResult.Token(googleCredential.idToken, googleCredential.uniqueId)
            } catch (e: GoogleIdTokenParsingException) {
                GoogleIdTokenResult.Failure(e)
            }
        }
    }

    override fun requestIdToken(
        activity: Activity,
        webClientId: String,
        callback: (GoogleIdTokenResult) -> Unit,
    ) {
        // An exception thrown here would reach the main thread's looper and end the app.
        try {
            val request =
                GetCredentialRequest
                    .Builder()
                    .addCredentialOption(GetSignInWithGoogleOption.Builder(webClientId).build())
                    .build()
            CredentialManager.create(activity).getCredentialAsync(
                activity,
                request,
                null,
                mainThread(),
                object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                    override fun onResult(result: GetCredentialResponse) = callback(idTokenFrom(result.credential))

                    override fun onError(e: GetCredentialException) = callback(GoogleIdTokenResult.Failure(e))
                },
            )
        } catch (e: Exception) {
            callback(GoogleIdTokenResult.Failure(e))
        }
    }

    override fun clearCredentialState(
        activity: Activity,
        callback: (Exception?) -> Unit,
    ) {
        try {
            CredentialManager.create(activity).clearCredentialStateAsync(
                ClearCredentialStateRequest(),
                null,
                mainThread(),
                object : CredentialManagerCallback<Void?, ClearCredentialException> {
                    override fun onResult(result: Void?) = callback(null)

                    override fun onError(e: ClearCredentialException) = callback(e)
                },
            )
        } catch (e: Exception) {
            callback(e)
        }
    }

    // Posts even from the main thread, which keeps the callbacks out of the try blocks above: their
    // catch would call one that throws a second time. On a device without a credential provider,
    // Credential Manager calls onError directly all the same, so the callbacks must not throw.
    private fun mainThread(): Executor {
        val handler = Handler(Looper.getMainLooper())
        return Executor { handler.post(it) }
    }
}
