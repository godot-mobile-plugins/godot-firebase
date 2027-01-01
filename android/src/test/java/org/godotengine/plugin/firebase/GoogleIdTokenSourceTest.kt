//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import android.os.Bundle
import androidx.credentials.CustomCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkObject
import io.mockk.unmockkAll
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

/**
 * Unit-tests for [CredentialManagerIdTokenSource.idTokenFrom], the part of the
 * Credential Manager flow that runs without an account picker.
 */
@DisplayName("CredentialManagerIdTokenSource.idTokenFrom()")
class GoogleIdTokenSourceTest {
    @AfterEach
    fun tearDown() {
        unmockkAll()
    }

    private val data = mockk<Bundle>(relaxed = true)

    // Makes the data parse to a credential holding the token "google-id-token" of one account.
    private fun parsesToToken() {
        val parsed = mockk<GoogleIdTokenCredential>()
        every { parsed.idToken } returns "google-id-token"
        every { parsed.uniqueId } returns "google-account-id"
        mockkObject(GoogleIdTokenCredential.Companion)
        every { GoogleIdTokenCredential.createFrom(data) } returns parsed
    }

    @Test
    @DisplayName("reads the ID token and the account's ID from a Google ID token credential")
    fun `reads the chosen account`() {
        parsesToToken()

        val result =
            CredentialManagerIdTokenSource.idTokenFrom(
                CustomCredential(GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL, data),
            )

        assertEquals(GoogleIdTokenResult.Token("google-id-token", "google-account-id"), result)
    }

    @Test
    @DisplayName("fails on a credential of another type")
    fun `fails on another credential type`() {
        parsesToToken()

        val result =
            CredentialManagerIdTokenSource.idTokenFrom(CustomCredential("com.example.OTHER_CREDENTIAL", data))

        assertTrue(result is GoogleIdTokenResult.Failure) { "Expected a failure, got $result" }
    }

    @Test
    @DisplayName("fails when the Google ID token credential cannot be parsed")
    fun `fails on a parsing error`() {
        val error = GoogleIdTokenParsingException(RuntimeException("Malformed token"))
        mockkObject(GoogleIdTokenCredential.Companion)
        every { GoogleIdTokenCredential.createFrom(data) } throws error

        val result =
            CredentialManagerIdTokenSource.idTokenFrom(
                CustomCredential(GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL, data),
            )

        assertEquals(GoogleIdTokenResult.Failure(error), result)
    }
}
