//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.GetCredentialUnsupportedException
import androidx.credentials.exceptions.NoCredentialException
import com.google.firebase.FirebaseNetworkException
import com.google.firebase.FirebaseTooManyRequestsException
import com.google.firebase.auth.FirebaseAuthException

/**
 * The codes that `auth_error` reports, the same on Android and iOS, and the native failures they
 * stand for. Any other failure reports [UNKNOWN]; its message keeps the native text.
 */
object AuthErrorCodes {
    // The user closed the account picker. Google reports some setup mistakes the same way, e.g. a
    // missing or wrong SHA-1 fingerprint.
    const val CANCELLED = "cancelled"

    // The device has no account to sign in with.
    const val NO_CREDENTIAL = "no_credential"

    // The device can't show the account picker, e.g. Credential Manager has no provider.
    const val UNAVAILABLE = "unavailable"

    // The app lacks the setup Google sign-in needs, such as default_web_client_id.
    const val NOT_CONFIGURED = "not_configured"

    const val NETWORK = "network"
    const val TOO_MANY_REQUESTS = "too_many_requests"
    const val CREDENTIAL_ALREADY_IN_USE = "credential_already_in_use"
    const val EMAIL_ALREADY_IN_USE = "email_already_in_use"
    const val ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL = "account_exists_with_different_credential"
    const val REQUIRES_RECENT_LOGIN = "requires_recent_login"
    const val USER_MISMATCH = "user_mismatch"

    // The sign-in provider, or creating or deleting accounts, is turned off in the Firebase console.
    const val OPERATION_NOT_ALLOWED = "operation_not_allowed"

    const val INVALID_CREDENTIAL = "invalid_credential"
    const val INVALID_EMAIL = "invalid_email"
    const val WRONG_PASSWORD = "wrong_password"
    const val WEAK_PASSWORD = "weak_password"
    const val USER_DISABLED = "user_disabled"
    const val USER_NOT_FOUND = "user_not_found"
    const val USER_TOKEN_EXPIRED = "user_token_expired"

    // Found by the plugin itself, not reported by Firebase.
    const val NO_USER = "no_user"
    const val NOT_ANONYMOUS = "not_anonymous"
    const val ALREADY_SIGNED_IN = "already_signed_in"
    const val NO_PENDING_CREDENTIAL = "no_pending_credential"

    const val UNKNOWN = "unknown"

    // Listed one by one, so a code Firebase adds later reports UNKNOWN until it is added here.
    private val FIREBASE_AUTH_CODES =
        mapOf(
            "ERROR_CREDENTIAL_ALREADY_IN_USE" to CREDENTIAL_ALREADY_IN_USE,
            "ERROR_EMAIL_ALREADY_IN_USE" to EMAIL_ALREADY_IN_USE,
            "ERROR_ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL" to ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL,
            "ERROR_REQUIRES_RECENT_LOGIN" to REQUIRES_RECENT_LOGIN,
            "ERROR_USER_MISMATCH" to USER_MISMATCH,
            "ERROR_OPERATION_NOT_ALLOWED" to OPERATION_NOT_ALLOWED,
            "ERROR_ADMIN_RESTRICTED_OPERATION" to OPERATION_NOT_ALLOWED,
            "ERROR_INVALID_CREDENTIAL" to INVALID_CREDENTIAL,
            "ERROR_INVALID_EMAIL" to INVALID_EMAIL,
            "ERROR_MISSING_EMAIL" to INVALID_EMAIL,
            "ERROR_WRONG_PASSWORD" to WRONG_PASSWORD,
            "ERROR_WEAK_PASSWORD" to WEAK_PASSWORD,
            "ERROR_USER_DISABLED" to USER_DISABLED,
            "ERROR_USER_NOT_FOUND" to USER_NOT_FOUND,
            "ERROR_USER_TOKEN_EXPIRED" to USER_TOKEN_EXPIRED,
        )

    // Firebase's library signs out whoever is signed in before it reports that a link, a
    // re-authentication or a reload failed with one of these.
    private val SIGNING_OUT = setOf(USER_DISABLED, USER_NOT_FOUND, USER_TOKEN_EXPIRED)

    /** The code for a failure that Credential Manager or Firebase reported. */
    fun of(error: Exception): String =
        when (error) {
            is GetCredentialCancellationException -> CANCELLED
            is NoCredentialException -> NO_CREDENTIAL
            is GetCredentialUnsupportedException, is GetCredentialProviderConfigurationException -> UNAVAILABLE
            is FirebaseNetworkException -> NETWORK
            is FirebaseTooManyRequestsException -> TOO_MANY_REQUESTS
            is FirebaseAuthException -> FIREBASE_AUTH_CODES[error.errorCode] ?: UNKNOWN
            else -> UNKNOWN
        }

    /**
     * Whether Firebase's library signs the user out itself when a link, a re-authentication or a
     * reload fails with [error].
     */
    fun signsUserOut(error: Exception): Boolean = of(error) in SIGNING_OUT
}
