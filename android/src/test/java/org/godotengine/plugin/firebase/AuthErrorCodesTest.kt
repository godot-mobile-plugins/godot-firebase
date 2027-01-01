//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialInterruptedException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.GetCredentialUnsupportedException
import androidx.credentials.exceptions.NoCredentialException
import com.google.firebase.FirebaseException
import com.google.firebase.FirebaseNetworkException
import com.google.firebase.FirebaseTooManyRequestsException
import com.google.firebase.auth.FirebaseAuthException
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.params.ParameterizedTest
import org.junit.jupiter.params.provider.CsvSource

@DisplayName("AuthErrorCodes")
class AuthErrorCodesTest {
    @Test
    fun `maps the account picker's failures`() {
        assertEquals("cancelled", AuthErrorCodes.of(GetCredentialCancellationException("Cancelled")))
        assertEquals("no_credential", AuthErrorCodes.of(NoCredentialException("No account")))
        assertEquals("unavailable", AuthErrorCodes.of(GetCredentialUnsupportedException("Unsupported")))
        assertEquals("unavailable", AuthErrorCodes.of(GetCredentialProviderConfigurationException("No provider")))
    }

    @Test
    fun `maps Firebase's network and rate limit failures`() {
        assertEquals("network", AuthErrorCodes.of(FirebaseNetworkException("Network error")))
        assertEquals("too_many_requests", AuthErrorCodes.of(FirebaseTooManyRequestsException("Blocked")))
    }

    @ParameterizedTest
    @CsvSource(
        "ERROR_CREDENTIAL_ALREADY_IN_USE, credential_already_in_use",
        "ERROR_EMAIL_ALREADY_IN_USE, email_already_in_use",
        "ERROR_ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL, account_exists_with_different_credential",
        "ERROR_REQUIRES_RECENT_LOGIN, requires_recent_login",
        "ERROR_USER_MISMATCH, user_mismatch",
        "ERROR_OPERATION_NOT_ALLOWED, operation_not_allowed",
        "ERROR_ADMIN_RESTRICTED_OPERATION, operation_not_allowed",
        "ERROR_INVALID_CREDENTIAL, invalid_credential",
        "ERROR_INVALID_EMAIL, invalid_email",
        "ERROR_MISSING_EMAIL, invalid_email",
        "ERROR_WRONG_PASSWORD, wrong_password",
        "ERROR_WEAK_PASSWORD, weak_password",
        "ERROR_USER_DISABLED, user_disabled",
        "ERROR_USER_NOT_FOUND, user_not_found",
        "ERROR_USER_TOKEN_EXPIRED, user_token_expired",
    )
    fun `maps each listed Firebase Auth error code`(
        errorCode: String,
        code: String,
    ) {
        assertEquals(code, AuthErrorCodes.of(FirebaseAuthException(errorCode, "Firebase error")))
    }

    @Test
    fun `reports unknown for any other failure`() {
        assertEquals("unknown", AuthErrorCodes.of(GetCredentialInterruptedException("Interrupted")))
        // A Firebase code outside the table: codes are listed one by one, not derived from Firebase's names.
        assertEquals("unknown", AuthErrorCodes.of(FirebaseAuthException("ERROR_INVALID_USER_TOKEN", "Invalid token")))
        // Android reports an already linked provider without a code.
        val alreadyLinked = FirebaseException("User has already been linked to the given provider.")
        assertEquals("unknown", AuthErrorCodes.of(alreadyLinked))
        assertEquals("unknown", AuthErrorCodes.of(IllegalStateException("Unexpected credential type")))
    }
}
