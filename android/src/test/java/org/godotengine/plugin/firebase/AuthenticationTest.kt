//
// © 2026-present Firebase Team https://github.com/firebase-team
//
package org.godotengine.plugin.firebase

import android.app.Activity
import android.content.res.Resources
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.gms.tasks.OnFailureListener
import com.google.android.gms.tasks.OnSuccessListener
import com.google.android.gms.tasks.Task
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseNetworkException
import com.google.firebase.auth.AuthCredential
import com.google.firebase.auth.AuthResult
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseAuthException
import com.google.firebase.auth.FirebaseAuthUserCollisionException
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.GoogleAuthProvider
import io.mockk.CapturingSlot
import io.mockk.clearAllMocks
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import io.mockk.slot
import io.mockk.spyk
import io.mockk.unmockkAll
import io.mockk.verify
import io.mockk.verifyOrder
import org.godotengine.godot.Dictionary
import org.godotengine.godot.Godot
import org.godotengine.plugin.firebase.fixtures.Fixtures
import org.godotengine.plugin.firebase.model.GodotFirebaseUser
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test
import org.junit.jupiter.params.ParameterizedTest
import org.junit.jupiter.params.provider.CsvSource
import org.junit.jupiter.params.provider.ValueSource

/**
 * Unit-tests for [Authentication].
 *
 * Firebase statics ([FirebaseAuth.getInstance], [GoogleAuthProvider.getCredential])
 * are intercepted with MockK's [mockkStatic] so no real Android runtime is
 * required, and a [FakeGoogleIdTokenSource] stands in for the account picker.
 * Every Task returned by the stubbed auth calls invokes its listener synchronously
 * via the helpers in [Fixtures], and the activity runs UI-thread work at once,
 * keeping tests entirely single-threaded.
 *
 * [mockkStatic] registrations are torn down in [tearDown] via [unmockkAll] so
 * each test starts from a clean slate.
 */
@DisplayName("Authentication")
class AuthenticationTest {
    // -------------------------------------------------------------------------
    // Shared mocks
    // -------------------------------------------------------------------------

    private lateinit var mockPlugin: FirebasePlugin
    private lateinit var mockFirebaseAuth: FirebaseAuth
    private lateinit var mockActivity: Activity
    private lateinit var mockResources: Resources
    private lateinit var googleIdTokens: FakeGoogleIdTokenSource
    private lateinit var mockGoogleCredential: AuthCredential
    private lateinit var mockGodot: Godot
    private lateinit var authentication: Authentication

    /** What the account picker answers once the user has chosen a Google account. */
    private val chosenAccount = GoogleIdTokenResult.Token("google-id-token", "google-account-id")

    /** What Firebase's library throws at once for an empty email address or password. */
    private val emptyValueError = IllegalArgumentException("Given String is empty or null")

    // -------------------------------------------------------------------------
    // Lifecycle
    // -------------------------------------------------------------------------

    @BeforeEach
    fun setUp() {
        // 1. INITIALIZE MOCKS FIRST
        mockFirebaseAuth = mockk(relaxed = true)

        // Mock Firebase early — BEFORE creating FirebasePlugin or Authentication
        mockkStatic(FirebaseApp::class)
        mockkStatic(FirebaseAuth::class) // ← Important: mock FirebaseAuth companion

        every { FirebaseApp.getInstance() } returns mockk(relaxed = true)

        // 2. NOW IT IS SAFE TO RETURN mockFirebaseAuth
        // This is the correct way to mock Firebase.auth (Kotlin extension)
        every { FirebaseAuth.getInstance() } returns mockFirebaseAuth

        mockGodot = mockk(relaxed = true)
        mockPlugin = spyk(FirebasePlugin(mockGodot), recordPrivateCalls = true)

        mockActivity = mockk(relaxed = true)
        mockResources = mockk(relaxed = true)
        every { mockActivity.runOnUiThread(any()) } answers { firstArg<Runnable>().run() }

        googleIdTokens = FakeGoogleIdTokenSource()
        mockGoogleCredential = mockk()
        mockkStatic(GoogleAuthProvider::class)
        every { GoogleAuthProvider.getCredential(any(), any()) } returns mockGoogleCredential

        // 3. Instantiate the class under test
        authentication = Authentication(mockPlugin, googleIdTokens)

        // Wire Activity helpers for init()
        every { mockActivity.resources } returns mockResources
        every { mockResources.getIdentifier(any(), any(), any()) } returns 1
        every { mockActivity.getString(any()) } returns "fake-web-client-id"
        every { mockActivity.packageName } returns "org.godotengine.demo"

        authentication.init(mockActivity)
    }

    @AfterEach
    fun tearDown() {
        unmockkAll()
        clearAllMocks()
    }

    // -------------------------------------------------------------------------
    // Helpers
    // -------------------------------------------------------------------------

    /** Stub a signed-in user on the mock FirebaseAuth instance. */
    private fun signInAs(user: FirebaseUser) {
        every { mockFirebaseAuth.currentUser } returns user
    }

    /** Stub FirebaseAuth so no user is currently signed in. */
    private fun signOutState() {
        every { mockFirebaseAuth.currentUser } returns null
    }

    /** The Dictionary that auth_error carries. */
    private fun authError(
        operation: String,
        code: String,
        message: String,
    ) = Dictionary().apply {
        this["operation"] = operation
        this["code"] = code
        this["message"] = message
    }

    /** Checks that [signal] went out once, carrying [user]'s data. */
    private fun verifyUserSignal(
        signal: String,
        user: FirebaseUser,
    ) {
        val sent = slot<Dictionary>()
        verify(exactly = 1) { mockPlugin.emitGodotSignal(signal, capture(sent)) }
        assertEquals(comparable(GodotFirebaseUser(user).getRawData()), comparable(sent.captured))
    }

    // An array equals only itself, so the provider IDs are compared as a list.
    private fun comparable(userData: Map<String, Any?>): Map<String, Any?> =
        userData.mapValues { (_, value) -> (value as? Array<*>)?.toList() ?: value }

    /** Checks that exactly one auth_error went out, with [error], before [failureSignal] with [message]. */
    private fun verifyReported(
        error: Dictionary,
        failureSignal: String,
        message: String,
    ) {
        verify(exactly = 1) { mockPlugin.emitGodotSignal("auth_error", any()) }
        verifyOrder {
            mockPlugin.emitGodotSignal("auth_error", error)
            mockPlugin.emitGodotSignal(failureSignal, message)
        }
    }

    /**
     * Stands in for Credential Manager: answers each token request with [result]
     * at once or, while it is null, keeps the request open in [pendingRequest];
     * answers each clear with [clearError] at once or, with [holdsClears], keeps
     * it open in [pendingClear].
     */
    private class FakeGoogleIdTokenSource : GoogleIdTokenSource {
        var result: GoogleIdTokenResult? = null
        var clearError: Exception? = null
        val requestedWebClientIds = mutableListOf<String>()
        var pendingRequest: ((GoogleIdTokenResult) -> Unit)? = null
        var clears = 0
        var holdsClears = false
        var pendingClear: ((Exception?) -> Unit)? = null

        override fun requestIdToken(
            activity: Activity,
            webClientId: String,
            callback: (GoogleIdTokenResult) -> Unit,
        ) {
            requestedWebClientIds.add(webClientId)
            val result = result
            if (result == null) {
                pendingRequest = callback
            } else {
                callback(result)
            }
        }

        override fun clearCredentialState(
            activity: Activity,
            callback: (Exception?) -> Unit,
        ) {
            clears++
            if (holdsClears) {
                pendingClear = callback
            } else {
                callback(clearError)
            }
        }
    }

    // =========================================================================
    // init()
    // =========================================================================

    @Nested
    @DisplayName("init()")
    inner class Init {
        @Test
        @DisplayName("leaves Google sign-in unconfigured when the web client ID resource is missing")
        fun `missing resource id aborts silently`() {
            // Simulate resource not found
            every { mockResources.getIdentifier(any(), any(), any()) } returns 0

            val freshAuth = Authentication(mockPlugin, googleIdTokens)
            freshAuth.init(mockActivity) // must not throw

            // signInWithGoogle should fail gracefully because there is no web client ID
            freshAuth.signInWithGoogle()

            verify { mockPlugin.emitGodotSignal("auth_failure", "Google Sign-In not initialized.") }
            assertTrue(googleIdTokens.requestedWebClientIds.isEmpty())
        }

        @ParameterizedTest(name = "web client ID: {0}")
        @ValueSource(strings = ["", " "])
        @DisplayName("leaves Google sign-in unconfigured when the web client ID is blank")
        fun `blank web client id counts as missing`(webClientId: String) {
            every { mockActivity.getString(any()) } returns webClientId
            val freshAuth = Authentication(mockPlugin, googleIdTokens)
            freshAuth.init(mockActivity)

            freshAuth.signInWithGoogle()

            assertFalse(freshAuth.isProviderAvailable("google.com"))
            verifyReported(
                authError("sign_in_with_google", "not_configured", "Google Sign-In not initialized."),
                "auth_failure",
                "Google Sign-In not initialized.",
            )
        }
    }

    // =========================================================================
    // isSignedIn()
    // =========================================================================

    @Nested
    @DisplayName("isSignedIn()")
    inner class IsSignedIn {
        @Test
        @DisplayName("returns true when FirebaseAuth has a current user")
        fun `returns true when user is present`() {
            signInAs(Fixtures.mockFirebaseUser())
            assertTrue(authentication.isSignedIn())
        }

        @Test
        @DisplayName("returns false when FirebaseAuth has no current user")
        fun `returns false when no user`() {
            signOutState()
            assertFalse(authentication.isSignedIn())
        }
    }

    // =========================================================================
    // getCurrentUser()
    // =========================================================================

    @Nested
    @DisplayName("getCurrentUser()")
    inner class GetCurrentUser {
        @Test
        @DisplayName("returns a Dictionary containing the current user's data")
        fun `wraps current user`() {
            signInAs(Fixtures.mockFirebaseUser(uid = "curr-uid"))
            val godotUser = authentication.getCurrentUser()
            assertEquals("curr-uid", godotUser["user_id"])
        }

        @Test
        @DisplayName("returns an empty Dictionary when no user is signed in")
        fun `returns empty dictionary when signed out`() {
            signOutState()
            assertTrue(authentication.getCurrentUser().isEmpty())
        }
    }

    // =========================================================================
    // createUser()
    // =========================================================================

    @Nested
    @DisplayName("createUser()")
    inner class CreateUser {
        @Test
        @DisplayName("emits auth_success with user data on success")
        fun `emits auth_success on success`() {
            val user = Fixtures.mockFirebaseUser(uid = "new-uid")
            signInAs(user)
            every {
                mockFirebaseAuth.createUserWithEmailAndPassword(any(), any())
            } returns Fixtures.successTask(Fixtures.mockAuthResult(user))

            authentication.createUser("new@example.com", "password")

            verify { mockPlugin.emitGodotSignal("auth_success", any()) }
        }

        @Test
        @DisplayName("emits auth_failure with error message on failure")
        fun `emits auth_failure on failure`() {
            every {
                mockFirebaseAuth.createUserWithEmailAndPassword(any(), any())
            } returns Fixtures.failureTask(RuntimeException("Email already in use"))

            authentication.createUser("taken@example.com", "password")

            verify { mockPlugin.emitGodotSignal("auth_failure", "Email already in use") }
        }

        @Test
        @DisplayName("emits auth_failure when auth succeeds but currentUser is null")
        fun `emits auth_failure when user is null post-creation`() {
            signOutState() // currentUser returns null after creation
            every {
                mockFirebaseAuth.createUserWithEmailAndPassword(any(), any())
            } returns Fixtures.successTask(Fixtures.mockAuthResult(null))

            authentication.createUser("ghost@example.com", "password")

            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "User creation succeeded but user is null.",
                )
            }
        }

        @ParameterizedTest
        @CsvSource(
            "new@example.com, '', weak_password, The password is empty.",
            "'', password, invalid_email, The email address is empty.",
            "'', '', weak_password, The password is empty.",
        )
        @DisplayName("emits auth_error and auth_failure for an empty email address or password")
        fun `fails for an empty value`(
            email: String,
            password: String,
            code: String,
            message: String,
        ) {
            every { mockFirebaseAuth.createUserWithEmailAndPassword(any(), any()) } throws emptyValueError

            authentication.createUser(email, password)

            verifyReported(authError("create_user", code, message), "auth_failure", message)
        }
    }

    // =========================================================================
    // signIn()
    // =========================================================================

    @Nested
    @DisplayName("signIn()")
    inner class SignIn {
        @Test
        @DisplayName("emits auth_success with user data on success")
        fun `emits auth_success on success`() {
            val user = Fixtures.mockFirebaseUser(uid = "signed-in-uid")
            signInAs(user)
            every {
                mockFirebaseAuth.signInWithEmailAndPassword(any(), any())
            } returns Fixtures.successTask(Fixtures.mockAuthResult(user))

            authentication.signIn("user@example.com", "password")

            verify { mockPlugin.emitGodotSignal("auth_success", any()) }
        }

        @Test
        @DisplayName("emits auth_failure on failure")
        fun `emits auth_failure on failure`() {
            every {
                mockFirebaseAuth.signInWithEmailAndPassword(any(), any())
            } returns Fixtures.failureTask(RuntimeException("Wrong password"))

            authentication.signIn("user@example.com", "wrong")

            verify { mockPlugin.emitGodotSignal("auth_failure", "Wrong password") }
        }

        @Test
        @DisplayName("emits auth_failure when sign-in succeeds but currentUser is null")
        fun `emits auth_failure when user is null post-signin`() {
            signOutState()
            every {
                mockFirebaseAuth.signInWithEmailAndPassword(any(), any())
            } returns Fixtures.successTask(Fixtures.mockAuthResult(null))

            authentication.signIn("user@example.com", "password")

            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Authentication succeeded but user is null.",
                )
            }
        }

        @ParameterizedTest
        @CsvSource(
            "user@example.com, '', wrong_password, The password is empty.",
            "'', password, invalid_email, The email address is empty.",
            "'', '', wrong_password, The password is empty.",
        )
        @DisplayName("emits auth_error and auth_failure for an empty email address or password")
        fun `fails for an empty value`(
            email: String,
            password: String,
            code: String,
            message: String,
        ) {
            every { mockFirebaseAuth.signInWithEmailAndPassword(any(), any()) } throws emptyValueError

            authentication.signIn(email, password)

            verifyReported(authError("sign_in", code, message), "auth_failure", message)
        }
    }

    // =========================================================================
    // signInAnonymously()
    // =========================================================================

    @Nested
    @DisplayName("signInAnonymously()")
    inner class SignInAnonymously {
        @Test
        @DisplayName("emits auth_success when sign-in succeeds")
        fun `emits auth_success on success`() {
            val anonUser = Fixtures.mockAnonymousFirebaseUser()
            // First call returns null (pre-check), second returns the user (post-sign-in)
            every { mockFirebaseAuth.currentUser } returnsMany listOf(null, anonUser)
            every {
                mockFirebaseAuth.signInAnonymously()
            } returns Fixtures.successTask(Fixtures.mockAuthResult(anonUser))

            authentication.signInAnonymously()

            verify { mockPlugin.emitGodotSignal("auth_success", any()) }
        }

        @Test
        @DisplayName("emits auth_failure when a user is already signed in")
        fun `emits auth_failure when already signed in`() {
            signInAs(Fixtures.mockFirebaseUser())

            authentication.signInAnonymously()

            verify { mockPlugin.emitGodotSignal("auth_failure", "User is already signed in.") }
            verify(exactly = 0) { mockFirebaseAuth.signInAnonymously() }
        }

        @Test
        @DisplayName("emits auth_failure on Firebase error")
        fun `emits auth_failure on failure`() {
            signOutState()
            every {
                mockFirebaseAuth.signInAnonymously()
            } returns Fixtures.failureTask(RuntimeException("Network error"))

            authentication.signInAnonymously()

            verify { mockPlugin.emitGodotSignal("auth_failure", "Network error") }
        }

        @Test
        @DisplayName("emits auth_failure when anon sign-in succeeds but currentUser is null")
        fun `emits auth_failure when user is null post-anon-signin`() {
            every { mockFirebaseAuth.currentUser } returns null
            every {
                mockFirebaseAuth.signInAnonymously()
            } returns Fixtures.successTask(Fixtures.mockAuthResult(null))

            authentication.signInAnonymously()

            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Anonymous sign-in succeeded but user is null.",
                )
            }
        }
    }

    // =========================================================================
    // signOut()
    // =========================================================================

    @Nested
    @DisplayName("signOut()")
    inner class SignOut {
        @Test
        @DisplayName("signs out of Firebase, forgets the Google account, then emits sign_out_success = true once")
        fun `emits sign_out_success true once`() {
            googleIdTokens.holdsClears = true

            authentication.signOut()

            verify { mockFirebaseAuth.signOut() }
            assertEquals(1, googleIdTokens.clears)
            verify(exactly = 0) { mockPlugin.emitGodotSignal("sign_out_success", any()) }

            googleIdTokens.pendingClear!!(null)

            verify(exactly = 1) { mockPlugin.emitGodotSignal("sign_out_success", any()) }
            verify { mockPlugin.emitGodotSignal("sign_out_success", true) }
        }

        @Test
        @DisplayName("still emits only sign_out_success = true when forgetting the Google account fails")
        fun `emits only sign_out_success true when clearing fails`() {
            googleIdTokens.clearError = RuntimeException("Clearing failed")

            authentication.signOut()

            verify(exactly = 1) { mockPlugin.emitGodotSignal("sign_out_success", any()) }
            verify { mockPlugin.emitGodotSignal("sign_out_success", true) }
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_failure", any()) }
        }

        @Test
        @DisplayName("emits sign_out_success = true without an activity")
        fun `emits sign_out_success true without an activity`() {
            val freshAuth = Authentication(mockPlugin, googleIdTokens)

            freshAuth.signOut()

            verify { mockFirebaseAuth.signOut() }
            assertEquals(0, googleIdTokens.clears)
            verify(exactly = 1) { mockPlugin.emitGodotSignal("sign_out_success", true) }
        }
    }

    // =========================================================================
    // sendVerificationEmail()
    // =========================================================================

    @Nested
    @DisplayName("sendVerificationEmail()")
    inner class SendVerificationEmail {
        @Test
        @DisplayName("emits email_verification_sent = true on success")
        fun `emits email_verification_sent true on success`() {
            val user = mockk<FirebaseUser>()
            every { user.sendEmailVerification() } returns Fixtures.successTask<Void?>(null)
            signInAs(user)

            authentication.sendVerificationEmail()

            verify { mockPlugin.emitGodotSignal("email_verification_sent", true) }
        }

        @Test
        @DisplayName("emits email_verification_sent = false and auth_failure on failure")
        fun `emits email_verification_sent false and auth_failure on failure`() {
            val user = mockk<FirebaseUser>()
            every {
                user.sendEmailVerification()
            } returns Fixtures.failureTask(RuntimeException("Rate limit exceeded"))
            signInAs(user)

            authentication.sendVerificationEmail()

            verify { mockPlugin.emitGodotSignal("email_verification_sent", false) }
            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Failed to send verification email: Rate limit exceeded",
                )
            }
        }

        @Test
        @DisplayName("reports no_user before email_verification_sent and auth_failure when nobody is signed in")
        fun `fails when signed out`() {
            signOutState()

            authentication.sendVerificationEmail()

            verify(exactly = 3) { mockPlugin.emitGodotSignal(any(), any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("send_verification_email", "no_user", "No user signed in."),
                )
                mockPlugin.emitGodotSignal("email_verification_sent", false)
                mockPlugin.emitGodotSignal("auth_failure", "Failed to send verification email: No user signed in.")
            }
        }
    }

    // =========================================================================
    // sendPasswordResetEmail()
    // =========================================================================

    @Nested
    @DisplayName("sendPasswordResetEmail()")
    inner class SendPasswordResetEmail {
        @Test
        @DisplayName("emits password_reset_sent = true on success")
        fun `emits password_reset_sent true on success`() {
            every {
                mockFirebaseAuth.sendPasswordResetEmail(any())
            } returns Fixtures.successTask<Void?>(null)

            authentication.sendPasswordResetEmail("user@example.com")

            verify { mockPlugin.emitGodotSignal("password_reset_sent", true) }
        }

        @Test
        @DisplayName("emits password_reset_sent = false and auth_failure on failure")
        fun `emits password_reset_sent false and auth_failure on failure`() {
            every {
                mockFirebaseAuth.sendPasswordResetEmail(any())
            } returns Fixtures.failureTask(RuntimeException("Invalid email"))

            authentication.sendPasswordResetEmail("bad@example.com")

            verify { mockPlugin.emitGodotSignal("password_reset_sent", false) }
            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Failed to send password reset email: Invalid email",
                )
            }
        }

        @Test
        @DisplayName("reports invalid_email before password_reset_sent and auth_failure for an empty email address")
        fun `fails for an empty email address`() {
            every { mockFirebaseAuth.sendPasswordResetEmail(any()) } throws emptyValueError

            authentication.sendPasswordResetEmail("")

            verify(exactly = 3) { mockPlugin.emitGodotSignal(any(), any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("send_password_reset_email", "invalid_email", "The email address is empty."),
                )
                mockPlugin.emitGodotSignal("password_reset_sent", false)
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Failed to send password reset email: The email address is empty.",
                )
            }
        }
    }

    // =========================================================================
    // deleteCurrentUser()
    // =========================================================================

    @Nested
    @DisplayName("deleteCurrentUser()")
    inner class DeleteCurrentUser {
        @Test
        @DisplayName("emits user_deleted = true on success")
        fun `emits user_deleted true on success`() {
            val user = mockk<FirebaseUser>()
            every { user.delete() } returns Fixtures.successTask<Void?>(null)
            signInAs(user)

            authentication.deleteCurrentUser()

            verify { mockPlugin.emitGodotSignal("user_deleted", true) }
        }

        @Test
        @DisplayName("emits user_deleted = false and auth_failure on failure")
        fun `emits user_deleted false and auth_failure on failure`() {
            val user = mockk<FirebaseUser>()
            every {
                user.delete()
            } returns Fixtures.failureTask(RuntimeException("Requires recent login"))
            signInAs(user)

            authentication.deleteCurrentUser()

            verify { mockPlugin.emitGodotSignal("user_deleted", false) }
            verify {
                mockPlugin.emitGodotSignal(
                    "auth_failure",
                    "Delete failed: Requires recent login",
                )
            }
        }

        @Test
        @DisplayName("reports no_user before user_deleted and auth_failure when nobody is signed in")
        fun `fails when signed out`() {
            signOutState()

            authentication.deleteCurrentUser()

            verify(exactly = 3) { mockPlugin.emitGodotSignal(any(), any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("delete_current_user", "no_user", "No user signed in."),
                )
                mockPlugin.emitGodotSignal("user_deleted", false)
                mockPlugin.emitGodotSignal("auth_failure", "Delete failed: No user signed in.")
            }
        }
    }

    // =========================================================================
    // linkAnonymousWithGoogle()
    // =========================================================================

    @Nested
    @DisplayName("linkAnonymousWithGoogle()")
    inner class LinkAnonymousWithGoogle {
        @Test
        @DisplayName("emits link_with_google_failure when no user is signed in")
        fun `emits link_failure when no user`() {
            signOutState()

            authentication.linkAnonymousWithGoogle()

            verify { mockPlugin.emitGodotSignal("link_with_google_failure", "No user signed in.") }
        }

        @Test
        @DisplayName("emits link_with_google_failure when current user is not anonymous")
        fun `emits link_failure when user is not anonymous`() {
            signInAs(Fixtures.mockFirebaseUser(isAnonymous = false))

            authentication.linkAnonymousWithGoogle()

            verify {
                mockPlugin.emitGodotSignal(
                    "link_with_google_failure",
                    "Current user is not anonymous.",
                )
            }
        }

        @Test
        @DisplayName("links the Google account chosen in the account picker")
        fun `links the chosen google account`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            val answer = slot<OnSuccessListener<AuthResult>>()
            every { anonymousUser.linkWithCredential(any()) } returns Fixtures.pendingTask(answer)
            googleIdTokens.result = chosenAccount

            authentication.linkAnonymousWithGoogle()

            assertEquals(listOf("fake-web-client-id"), googleIdTokens.requestedWebClientIds)
            verify { GoogleAuthProvider.getCredential("google-id-token", null) }
            verify { anonymousUser.linkWithCredential(mockGoogleCredential) }

            // Once linked, the user keeps the uid and is no longer anonymous.
            val linkedUser = Fixtures.mockFirebaseUser(uid = anonymousUser.uid)
            signInAs(linkedUser)
            answer.captured.onSuccess(Fixtures.mockAuthResult(linkedUser))

            verifyUserSignal("link_with_google_success", linkedUser)
        }

        @Test
        @DisplayName("emits link_with_google_failure when no Google account is chosen")
        fun `emits link_failure when the account picker fails`() {
            signInAs(Fixtures.mockAnonymousFirebaseUser())
            googleIdTokens.result = GoogleIdTokenResult.Failure(GetCredentialCancellationException("Cancelled"))

            authentication.linkAnonymousWithGoogle()

            verify { mockPlugin.emitGodotSignal("link_with_google_failure", "Cancelled") }
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_failure", any()) }
        }

        @Test
        @DisplayName("emits link_with_google_failure when the web client ID resource is missing")
        fun `emits link_failure when google sign-in is not configured`() {
            every { mockResources.getIdentifier(any(), any(), any()) } returns 0
            val freshAuth = Authentication(mockPlugin, googleIdTokens)
            freshAuth.init(mockActivity)
            signInAs(Fixtures.mockAnonymousFirebaseUser())

            freshAuth.linkAnonymousWithGoogle()

            verify { mockPlugin.emitGodotSignal("link_with_google_failure", "Google Sign-In not initialized.") }
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_failure", any()) }
            assertTrue(googleIdTokens.requestedWebClientIds.isEmpty())
        }

        @Test
        @DisplayName("emits link_with_google_failure when Firebase refuses the link")
        fun `emits link_failure when the link fails`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            every { anonymousUser.linkWithCredential(any()) } returns
                Fixtures.failureTask(RuntimeException("Credential already in use"))
            googleIdTokens.result = chosenAccount

            authentication.linkAnonymousWithGoogle()

            verify { mockPlugin.emitGodotSignal("link_with_google_failure", "Credential already in use") }
        }

        @Test
        @DisplayName("emits link_with_google_failure when the user stopped being anonymous while the picker was open")
        fun `rechecks the user once an account is chosen`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            authentication.linkAnonymousWithGoogle()
            val signedInUser = Fixtures.mockFirebaseUser(uid = anonymousUser.uid)
            signInAs(signedInUser)

            googleIdTokens.pendingRequest!!(chosenAccount)

            verify { mockPlugin.emitGodotSignal("link_with_google_failure", "Current user is not anonymous.") }
            verify(exactly = 0) { signedInUser.linkWithCredential(any()) }
        }

        @Test
        @DisplayName("does not turn the next Google sign-in into a link after a failed link")
        fun `failed link leaves the next sign-in alone`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            googleIdTokens.result = GoogleIdTokenResult.Failure(GetCredentialCancellationException("Cancelled"))
            authentication.linkAnonymousWithGoogle()

            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(anonymousUser))
            googleIdTokens.result = chosenAccount
            authentication.signInWithGoogle()

            verify { mockFirebaseAuth.signInWithCredential(mockGoogleCredential) }
            verify(exactly = 0) { anonymousUser.linkWithCredential(any()) }
        }
    }

    // =========================================================================
    // signInWithGoogle()
    // =========================================================================

    @Nested
    @DisplayName("signInWithGoogle()")
    inner class SignInWithGoogle {
        @Test
        @DisplayName("signs in to Firebase with the Google account chosen in the account picker")
        fun `signs in with the chosen google account`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(user))
            googleIdTokens.result = chosenAccount

            authentication.signInWithGoogle()

            assertEquals(listOf("fake-web-client-id"), googleIdTokens.requestedWebClientIds)
            verify { GoogleAuthProvider.getCredential("google-id-token", null) }
            verify { mockFirebaseAuth.signInWithCredential(mockGoogleCredential) }
            verify { mockPlugin.emitGodotSignal("auth_success", any()) }
        }

        @Test
        @DisplayName("emits auth_failure when no Google account is chosen")
        fun `emits auth_failure when the account picker fails`() {
            googleIdTokens.result = GoogleIdTokenResult.Failure(GetCredentialCancellationException("Cancelled"))

            authentication.signInWithGoogle()

            verify { mockPlugin.emitGodotSignal("auth_failure", "Cancelled") }
            verify(exactly = 0) { mockFirebaseAuth.signInWithCredential(any()) }
        }

        @Test
        @DisplayName("emits auth_failure when Firebase refuses the Google credential")
        fun `emits auth_failure when firebase sign-in fails`() {
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.failureTask(RuntimeException("Invalid credential"))
            googleIdTokens.result = chosenAccount

            authentication.signInWithGoogle()

            verify { mockPlugin.emitGodotSignal("auth_failure", "Invalid credential") }
        }
    }

    // =========================================================================
    // reauthenticateWithGoogle()
    // =========================================================================

    @Nested
    @DisplayName("reauthenticateWithGoogle()")
    inner class ReauthenticateWithGoogle {
        @ParameterizedTest(name = "listed as {0}")
        @ValueSource(strings = ["google-account-id", "https://accounts.google.com/google-account-id"])
        @DisplayName("re-authenticates the signed-in user with the Google account chosen in the account picker")
        fun `reauthenticates with the chosen google account`(listedId: String) {
            val user = signInLinkedTo(listedId)
            every { user.reauthenticate(any()) } returns Fixtures.successTask<Void?>(null)
            googleIdTokens.result = chosenAccount

            authentication.reauthenticateWithGoogle()

            assertEquals(listOf("fake-web-client-id"), googleIdTokens.requestedWebClientIds)
            verify { GoogleAuthProvider.getCredential("google-id-token", null) }
            verify { user.reauthenticate(mockGoogleCredential) }
            verifyUserSignal("reauthenticate_success", user)
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_success", any()) }
        }

        @Test
        @DisplayName("reports a re-authentication without a signed-in user as no_user, without the account picker")
        fun `reports no_user without a user`() {
            signOutState()

            authentication.reauthenticateWithGoogle()

            verifyReported(
                authError("reauthenticate_with_google", "no_user", "No user signed in."),
                "reauthenticate_failure",
                "No user signed in.",
            )
            assertTrue(googleIdTokens.requestedWebClientIds.isEmpty())
        }

        @Test
        @DisplayName("reports a closed account picker as cancelled on reauthenticate_failure")
        fun `reports a cancelled reauthentication`() {
            signInAs(Fixtures.mockFirebaseUser())
            googleIdTokens.result = GoogleIdTokenResult.Failure(GetCredentialCancellationException("Cancelled"))

            authentication.reauthenticateWithGoogle()

            verifyReported(
                authError("reauthenticate_with_google", "cancelled", "Cancelled"),
                "reauthenticate_failure",
                "Cancelled",
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_failure", any()) }
        }

        @Test
        @DisplayName("reports a Google account other than the user's as user_mismatch, without asking Firebase")
        fun `reports the google account of somebody else`() {
            val user = signInLinkedTo("google-account-of-the-user")
            googleIdTokens.result = chosenAccount

            authentication.reauthenticateWithGoogle()

            val message = "The chosen Google account isn't linked to the signed-in user."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
            // Both can sign the user out: the first when the chosen account has no Firebase user, the
            // second when the user's sign-in has expired.
            verify(exactly = 0) { user.reauthenticate(any()) }
            verify(exactly = 0) { user.reload() }
        }

        @Test
        @DisplayName("reports a Google account as user_mismatch when the reloaded user has none")
        fun `reports a google account that is linked nowhere`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            val reloaded = reauthenticateUntilReloaded(user)

            reloaded.onSuccess(null)

            val message = "The chosen Google account isn't linked to the signed-in user."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
            verify(exactly = 0) { user.reauthenticate(any()) }
        }

        @Test
        @DisplayName("re-authenticates with a Google account that was linked on another device")
        fun `looks for an account linked elsewhere`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            every { user.reauthenticate(any()) } returns Fixtures.successTask<Void?>(null)
            val reloaded = reauthenticateUntilReloaded(user)

            linkToGoogle(user, chosenAccount.accountId)
            reloaded.onSuccess(null)

            verify { user.reauthenticate(mockGoogleCredential) }
            verifyUserSignal("reauthenticate_success", user)
        }

        @Test
        @DisplayName("reports another user signed in while the user is reloaded as user_mismatch")
        fun `reauthenticates only the user who asked after a reload`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            val reloaded = reauthenticateUntilReloaded(user)
            val otherUser = Fixtures.mockFirebaseUser(uid = "uid-other")
            linkToGoogle(otherUser, chosenAccount.accountId)
            signInAs(otherUser)

            reloaded.onSuccess(null)

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
            verify(exactly = 0) { otherUser.reauthenticate(any()) }
        }

        @Test
        @DisplayName("reports a user who can't be reloaded with the reload's code")
        fun `reports a failed reload`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            every { user.reload() } returns Fixtures.failureTask(FirebaseNetworkException("Offline"))
            googleIdTokens.result = chosenAccount

            authentication.reauthenticateWithGoogle()

            verifyReported(
                authError("reauthenticate_with_google", "network", "Offline"),
                "reauthenticate_failure",
                "Offline",
            )
            verify(exactly = 0) { user.reauthenticate(any()) }
        }

        @Test
        @DisplayName("reports a reload that failed after another user signed in as user_mismatch")
        fun `reports no failed reload to another user`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            val failure = slot<OnFailureListener>()
            reauthenticateUntilReloaded(user, failure)
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            failure.captured.onFailure(FirebaseNetworkException("Offline"))

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
        }

        @Test
        @DisplayName("reports a user whom Firebase signed out during the reload with Firebase's code")
        fun `reports why the reload signed the user out`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            val failure = slot<OnFailureListener>()
            reauthenticateUntilReloaded(user, failure)
            signOutState()

            failure.captured.onFailure(FirebaseAuthException("ERROR_USER_TOKEN_EXPIRED", "Expired"))

            verifyReported(
                authError("reauthenticate_with_google", "user_token_expired", "Expired"),
                "reauthenticate_failure",
                "Expired",
            )
        }

        @Test
        @DisplayName("reports a re-authentication that Firebase refuses with Firebase's code")
        fun `reports a refused reauthentication`() {
            val user = signInLinkedTo(chosenAccount.accountId)
            every { user.reauthenticate(any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_USER_DISABLED", "Disabled"))
            googleIdTokens.result = chosenAccount

            authentication.reauthenticateWithGoogle()

            verifyReported(
                authError("reauthenticate_with_google", "user_disabled", "Disabled"),
                "reauthenticate_failure",
                "Disabled",
            )
        }

        @Test
        @DisplayName("reports a user who signed out while the picker was open as no_user")
        fun `rechecks the user once an account is chosen`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            authentication.reauthenticateWithGoogle()
            signOutState()

            googleIdTokens.pendingRequest!!(chosenAccount)

            verifyReported(
                authError("reauthenticate_with_google", "no_user", "No user signed in."),
                "reauthenticate_failure",
                "No user signed in.",
            )
            verify(exactly = 0) { user.reauthenticate(any()) }
        }

        @Test
        @DisplayName("reports another user signed in while the picker was open as user_mismatch")
        fun `reauthenticates only the user who asked`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            authentication.reauthenticateWithGoogle()
            val otherUser = Fixtures.mockFirebaseUser(uid = "uid-other")
            every { otherUser.reauthenticate(any()) } returns Fixtures.successTask<Void?>(null)
            signInAs(otherUser)

            googleIdTokens.pendingRequest!!(chosenAccount)

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
            verify(exactly = 0) { user.reauthenticate(any()) }
            verify(exactly = 0) { otherUser.reauthenticate(any()) }
        }

        @Test
        @DisplayName("reports another user signed in before the picker failed as user_mismatch")
        fun `reports no failed picker to another user`() {
            signInAs(Fixtures.mockFirebaseUser())
            authentication.reauthenticateWithGoogle()
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            val cancelled = GetCredentialCancellationException("Cancelled")
            googleIdTokens.pendingRequest!!(GoogleIdTokenResult.Failure(cancelled))

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
        }

        @Test
        @DisplayName("reports another user signed in before Firebase answered as user_mismatch")
        fun `reports no success once another user signed in`() {
            val answer = reauthenticateUntilFirebaseAnswers()
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            answer.onSuccess(null)

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("reauthenticate_success", any()) }
        }

        @Test
        @DisplayName("reports a user who signed out before Firebase answered as no_user")
        fun `reports no success once the user signed out`() {
            val answer = reauthenticateUntilFirebaseAnswers()
            signOutState()

            answer.onSuccess(null)

            verifyReported(
                authError("reauthenticate_with_google", "no_user", "No user signed in."),
                "reauthenticate_failure",
                "No user signed in.",
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("reauthenticate_success", any()) }
        }

        @Test
        @DisplayName("reports a re-authentication refused after another user signed in as user_mismatch")
        fun `reports no refused reauthentication to another user`() {
            val refusal = slot<OnFailureListener>()
            reauthenticateUntilFirebaseAnswers(refusal)
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            refusal.captured.onFailure(FirebaseNetworkException("Offline"))

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("reauthenticate_with_google", "user_mismatch", message),
                "reauthenticate_failure",
                message,
            )
        }

        private fun signInLinkedTo(accountId: String): FirebaseUser {
            val user = Fixtures.mockFirebaseUser()
            linkToGoogle(user, accountId)
            signInAs(user)
            return user
        }

        private fun linkToGoogle(
            user: FirebaseUser,
            accountId: String,
        ) {
            every { user.providerData } returns
                listOf(Fixtures.mockUserInfo("firebase"), Fixtures.mockUserInfo("google.com", accountId))
        }

        /** Starts a re-authentication that waits for [user]'s reload; returns what takes its answer. */
        private fun reauthenticateUntilReloaded(
            user: FirebaseUser,
            failure: CapturingSlot<OnFailureListener> = slot(),
        ): OnSuccessListener<Void?> {
            val success = slot<OnSuccessListener<Void?>>()
            every { user.reload() } returns Fixtures.pendingTask(success, failure)
            googleIdTokens.result = chosenAccount
            authentication.reauthenticateWithGoogle()
            return success.captured
        }

        /** Starts a re-authentication that Firebase hasn't answered yet; returns what takes the answer. */
        private fun reauthenticateUntilFirebaseAnswers(
            refusal: CapturingSlot<OnFailureListener> = slot(),
        ): OnSuccessListener<Void?> {
            val user = signInLinkedTo(chosenAccount.accountId)
            val success = slot<OnSuccessListener<Void?>>()
            every { user.reauthenticate(any()) } returns Fixtures.pendingTask(success, refusal)
            googleIdTokens.result = chosenAccount
            authentication.reauthenticateWithGoogle()
            return success.captured
        }
    }

    // =========================================================================
    // signInWithPendingCredential() and the credential a refused link keeps
    // =========================================================================

    @Nested
    @DisplayName("signInWithPendingCredential()")
    inner class SignInWithPendingCredential {
        private lateinit var anonymousUser: FirebaseUser
        private lateinit var updatedCredential: AuthCredential

        @BeforeEach
        fun setUpAnonymousUser() {
            anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            updatedCredential = mockk()
            signInAs(anonymousUser)
            googleIdTokens.result = chosenAccount
        }

        /** Firebase's answer for a Google account that belongs to another user, without an updated credential. */
        private fun inUse(): FirebaseAuthUserCollisionException =
            FirebaseAuthUserCollisionException("ERROR_CREDENTIAL_ALREADY_IN_USE", "In use")

        /** The same answer carrying the credential Firebase returns to sign in to that account. */
        private fun inUse(updated: AuthCredential): FirebaseAuthUserCollisionException =
            mockk {
                every { errorCode } returns "ERROR_CREDENTIAL_ALREADY_IN_USE"
                every { message } returns "In use"
                every { updatedCredential } returns updated
            }

        /** Links the anonymous user to the picker's Google account; Firebase refuses with [error]. */
        private fun refuseLink(error: Exception) {
            every { anonymousUser.linkWithCredential(any()) } returns Fixtures.failureTask(error)
            authentication.linkAnonymousWithGoogle()
        }

        @Test
        @DisplayName("signs in once with the credential Firebase returned for a Google account in use")
        fun `signs in once with the updated credential`() {
            refuseLink(inUse(updatedCredential))
            assertTrue(authentication.hasPendingCredential())
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(anonymousUser))

            authentication.signInWithPendingCredential()

            verify { mockFirebaseAuth.signInWithCredential(updatedCredential) }
            verify { mockPlugin.emitGodotSignal("auth_success", any()) }
            assertFalse(authentication.hasPendingCredential())
        }

        @Test
        @DisplayName("keeps the link's own credential when Firebase returns no other")
        fun `keeps the link's credential without an updated one`() {
            refuseLink(inUse())
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(anonymousUser))

            authentication.signInWithPendingCredential()

            verify { mockFirebaseAuth.signInWithCredential(mockGoogleCredential) }
        }

        @Test
        @DisplayName("keeps no credential when a link fails for another reason")
        fun `keeps nothing after another failure`() {
            refuseLink(FirebaseNetworkException("Network error"))

            assertFalse(authentication.hasPendingCredential())
        }

        @Test
        @DisplayName("keeps the credential before it reports the refused link")
        fun `keeps the credential before reporting`() {
            var keptWhenReported = false
            every { mockPlugin.emitGodotSignal("auth_error", any()) } answers {
                keptWhenReported = authentication.hasPendingCredential()
            }

            refuseLink(inUse(updatedCredential))

            assertTrue(keptWhenReported)
        }

        @Test
        @DisplayName("reports a sign-in without a kept credential as no_pending_credential")
        fun `reports no_pending_credential`() {
            authentication.signInWithPendingCredential()

            verifyReported(
                authError("sign_in_with_pending_credential", "no_pending_credential", "No pending credential."),
                "auth_failure",
                "No pending credential.",
            )
            verify(exactly = 0) { mockFirebaseAuth.signInWithCredential(any()) }
        }

        @Test
        @DisplayName("reports a kept credential that Firebase refuses with its code")
        fun `reports a refused pending credential`() {
            refuseLink(inUse(updatedCredential))
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_USER_DISABLED", "Disabled"))

            authentication.signInWithPendingCredential()

            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("sign_in_with_pending_credential", "user_disabled", "Disabled"),
                )
                mockPlugin.emitGodotSignal("auth_failure", "Disabled")
            }
        }

        @Test
        @DisplayName("drops the credential on sign-out")
        fun `drops the credential on sign-out`() {
            refuseLink(inUse(updatedCredential))

            authentication.signOut()

            assertFalse(authentication.hasPendingCredential())
        }

        @Test
        @DisplayName("drops the credential when a Google sign-in, link or re-authentication starts")
        fun `drops the credential when a google flow starts`() {
            val starts =
                mapOf<String, () -> Unit>(
                    "sign_in_with_google" to authentication::signInWithGoogle,
                    "link_anonymous_with_google" to authentication::linkAnonymousWithGoogle,
                    "reauthenticate_with_google" to authentication::reauthenticateWithGoogle,
                )
            starts.forEach { (operation, start) ->
                googleIdTokens.result = chosenAccount
                refuseLink(inUse(updatedCredential))
                assertTrue(authentication.hasPendingCredential()) { "kept before $operation" }
                googleIdTokens.result = null

                start()

                assertFalse(authentication.hasPendingCredential()) { "kept after $operation started" }
            }
        }

        /** The sign-ins without Google, by the names GDScript calls them by. Firebase gives each [answer]. */
        private fun otherSignIns(answer: Task<AuthResult>): Map<String, () -> Unit> {
            every { mockFirebaseAuth.createUserWithEmailAndPassword(any(), any()) } returns answer
            every { mockFirebaseAuth.signInWithEmailAndPassword(any(), any()) } returns answer
            every { mockFirebaseAuth.signInAnonymously() } returns answer
            return mapOf(
                "create_user" to { authentication.createUser("user@example.com", "password") },
                "sign_in" to { authentication.signIn("user@example.com", "password") },
                "sign_in_anonymously" to authentication::signInAnonymously,
            )
        }

        @Test
        @DisplayName("drops the credential before create_user, sign_in or sign_in_anonymously reports its success")
        fun `drops the credential when another user signs in`() {
            val newUser = Fixtures.mockFirebaseUser()
            val onSuccess = slot<OnSuccessListener<AuthResult>>()
            var keptWhenReported: Boolean? = null
            every { mockPlugin.emitGodotSignal("auth_success", any()) } answers {
                keptWhenReported = authentication.hasPendingCredential()
            }
            otherSignIns(Fixtures.pendingTask(onSuccess)).forEach { (operation, signIn) ->
                signInAs(anonymousUser)
                refuseLink(inUse(updatedCredential))
                assertTrue(authentication.hasPendingCredential()) { "kept before $operation" }
                // sign_in_anonymously() needs nobody signed in, as after delete_current_user().
                signOutState()
                keptWhenReported = null

                signIn()
                signInAs(newUser)
                onSuccess.captured.onSuccess(Fixtures.mockAuthResult(newUser))

                assertEquals(false, keptWhenReported) { "kept when $operation reported its success" }
            }
        }

        @Test
        @DisplayName("drops a credential kept during a Google sign-in before that sign-in reports its success")
        fun `drops a credential kept during a google sign-in`() {
            val googleUser = Fixtures.mockFirebaseUser()
            val onSuccess = slot<OnSuccessListener<AuthResult>>()
            every { mockFirebaseAuth.signInWithCredential(any()) } returns Fixtures.pendingTask(onSuccess)
            var keptWhenReported: Boolean? = null
            every { mockPlugin.emitGodotSignal("auth_success", any()) } answers {
                keptWhenReported = authentication.hasPendingCredential()
            }
            val googleSignIns =
                mapOf<String, () -> Unit>(
                    "sign_in_with_google" to authentication::signInWithGoogle,
                    "sign_in_with_pending_credential" to authentication::signInWithPendingCredential,
                )
            googleSignIns.forEach { (operation, signIn) ->
                signInAs(anonymousUser)
                refuseLink(inUse(updatedCredential))
                signIn()
                // The anonymous user is still signed in and can link again until Firebase answers.
                refuseLink(inUse(updatedCredential))
                assertTrue(authentication.hasPendingCredential()) { "kept during $operation" }
                keptWhenReported = null

                signInAs(googleUser)
                onSuccess.captured.onSuccess(Fixtures.mockAuthResult(googleUser))

                assertEquals(false, keptWhenReported) { "kept when $operation reported its success" }
            }
        }

        @Test
        @DisplayName("keeps the credential when create_user, sign_in or sign_in_anonymously fails")
        fun `keeps the credential when another sign-in fails`() {
            refuseLink(inUse(updatedCredential))
            signOutState()
            val failure = Fixtures.failureTask<AuthResult>(FirebaseNetworkException("Network error"))

            otherSignIns(failure).forEach { (operation, signIn) ->
                signIn()

                assertTrue(authentication.hasPendingCredential()) { "dropped by a failed $operation" }
            }
        }

        @Test
        @DisplayName("signs in with the credential after delete_current_user deleted the anonymous user")
        fun `keeps the credential for a deleted user`() {
            refuseLink(inUse(updatedCredential))
            every { anonymousUser.delete() } returns Fixtures.successTask<Void?>(null)
            authentication.deleteCurrentUser()
            signOutState()
            every { mockFirebaseAuth.signInWithCredential(any()) } returns Fixtures.pendingTask(slot())

            authentication.signInWithPendingCredential()

            verify { mockFirebaseAuth.signInWithCredential(updatedCredential) }
        }

        @Test
        @DisplayName("keeps nothing from a refusal that arrives in the middle of a sign-out")
        fun `ignores a refusal answered during a sign-out`() {
            val answer = slot<OnFailureListener>()
            every { anonymousUser.linkWithCredential(any()) } returns Fixtures.pendingTask(slot(), answer)
            authentication.linkAnonymousWithGoogle()
            // sign_out() runs on Godot's render thread while Firebase answers on the UI thread, so the
            // user can still be signed in when the answer arrives.
            val refusal = inUse(updatedCredential)
            every { mockFirebaseAuth.signOut() } answers { answer.captured.onFailure(refusal) }

            authentication.signOut()

            assertFalse(authentication.hasPendingCredential())
        }

        @Test
        @DisplayName("keeps nothing from a refusal that arrives after another Google flow started")
        fun `ignores a refusal answered after another google flow started`() {
            val refused = Fixtures.failureTask<AuthResult>(inUse(updatedCredential))
            every { anonymousUser.linkWithCredential(any()) } answers {
                googleIdTokens.result = null
                authentication.signInWithGoogle()
                refused
            }

            authentication.linkAnonymousWithGoogle()

            assertFalse(authentication.hasPendingCredential())
        }
    }

    // =========================================================================
    // isProviderAvailable()
    // =========================================================================

    @Nested
    @DisplayName("isProviderAvailable()")
    inner class IsProviderAvailable {
        @Test
        @DisplayName("answers true for Google once the web client ID is known")
        fun `google is available when configured`() {
            assertTrue(authentication.isProviderAvailable("google.com"))
        }

        @Test
        @DisplayName("answers false for Google when the web client ID resource is missing")
        fun `google is unavailable without the web client id`() {
            every { mockResources.getIdentifier(any(), any(), any()) } returns 0
            val freshAuth = Authentication(mockPlugin, googleIdTokens)
            freshAuth.init(mockActivity)

            assertFalse(freshAuth.isProviderAvailable("google.com"))
        }

        @Test
        @DisplayName("answers true for email and anonymous sign-in, false for providers the plugin lacks")
        fun `answers by provider id`() {
            assertTrue(authentication.isProviderAvailable("password"))
            assertTrue(authentication.isProviderAvailable("anonymous"))
            assertFalse(authentication.isProviderAvailable("apple.com"))
            assertFalse(authentication.isProviderAvailable("phone"))
            assertFalse(authentication.isProviderAvailable(""))
        }
    }

    // =========================================================================
    // auth_error
    // =========================================================================

    @Nested
    @DisplayName("auth_error")
    inner class AuthError {
        @Test
        @DisplayName("reports a refused email sign-in with its code before auth_failure")
        fun `reports a failed sign_in`() {
            every { mockFirebaseAuth.signInWithEmailAndPassword(any(), any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_WRONG_PASSWORD", "The password is invalid."))

            authentication.signIn("user@example.com", "wrong")

            verifyReported(
                authError("sign_in", "wrong_password", "The password is invalid."),
                "auth_failure",
                "The password is invalid.",
            )
        }

        @Test
        @DisplayName("reports a refused account creation as create_user")
        fun `reports a failed create_user`() {
            every { mockFirebaseAuth.createUserWithEmailAndPassword(any(), any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_EMAIL_ALREADY_IN_USE", "Email in use"))

            authentication.createUser("taken@example.com", "password")

            verifyReported(
                authError("create_user", "email_already_in_use", "Email in use"),
                "auth_failure",
                "Email in use",
            )
        }

        @Test
        @DisplayName("reports a success without a user as unknown")
        fun `reports a missing user after success as unknown`() {
            signOutState()
            every { mockFirebaseAuth.signInWithEmailAndPassword(any(), any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(null))

            authentication.signIn("user@example.com", "password")

            verifyReported(
                authError("sign_in", "unknown", "Authentication succeeded but user is null."),
                "auth_failure",
                "Authentication succeeded but user is null.",
            )
        }

        @Test
        @DisplayName("reports an anonymous sign-in over a signed-in user as already_signed_in")
        fun `reports sign_in_anonymously when already signed in`() {
            signInAs(Fixtures.mockFirebaseUser())

            authentication.signInAnonymously()

            verifyReported(
                authError("sign_in_anonymously", "already_signed_in", "User is already signed in."),
                "auth_failure",
                "User is already signed in.",
            )
        }

        @Test
        @DisplayName("reports a failed anonymous sign-in with Firebase's code")
        fun `reports a failed sign_in_anonymously`() {
            signOutState()
            every { mockFirebaseAuth.signInAnonymously() } returns
                Fixtures.failureTask(FirebaseNetworkException("Network error"))

            authentication.signInAnonymously()

            verifyReported(
                authError("sign_in_anonymously", "network", "Network error"),
                "auth_failure",
                "Network error",
            )
        }

        @Test
        @DisplayName("reports a closed account picker as cancelled")
        fun `reports a cancelled sign_in_with_google`() {
            googleIdTokens.result = GoogleIdTokenResult.Failure(GetCredentialCancellationException("Cancelled"))

            authentication.signInWithGoogle()

            verifyReported(authError("sign_in_with_google", "cancelled", "Cancelled"), "auth_failure", "Cancelled")
        }

        @Test
        @DisplayName("reports Google sign-in without a web client ID as not_configured")
        fun `reports sign_in_with_google when not configured`() {
            every { mockResources.getIdentifier(any(), any(), any()) } returns 0
            val freshAuth = Authentication(mockPlugin, googleIdTokens)
            freshAuth.init(mockActivity)

            freshAuth.signInWithGoogle()

            verifyReported(
                authError("sign_in_with_google", "not_configured", "Google Sign-In not initialized."),
                "auth_failure",
                "Google Sign-In not initialized.",
            )
        }

        @Test
        @DisplayName("reports a Google credential that Firebase refuses")
        fun `reports a failed firebase sign-in with google`() {
            every { mockFirebaseAuth.signInWithCredential(any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_USER_DISABLED", "Disabled"))
            googleIdTokens.result = chosenAccount

            authentication.signInWithGoogle()

            verifyReported(authError("sign_in_with_google", "user_disabled", "Disabled"), "auth_failure", "Disabled")
        }

        @Test
        @DisplayName("reports a link without a signed-in user as no_user")
        fun `reports link without a user`() {
            signOutState()

            authentication.linkAnonymousWithGoogle()

            verifyReported(
                authError("link_anonymous_with_google", "no_user", "No user signed in."),
                "link_with_google_failure",
                "No user signed in.",
            )
        }

        @Test
        @DisplayName("reports a link for a user who isn't anonymous as not_anonymous")
        fun `reports link for a user who is not anonymous`() {
            signInAs(Fixtures.mockFirebaseUser(isAnonymous = false))

            authentication.linkAnonymousWithGoogle()

            verifyReported(
                authError("link_anonymous_with_google", "not_anonymous", "Current user is not anonymous."),
                "link_with_google_failure",
                "Current user is not anonymous.",
            )
        }

        @Test
        @DisplayName("reports a device without a Google account as no_credential on the link")
        fun `reports link without an account on the device`() {
            signInAs(Fixtures.mockAnonymousFirebaseUser())
            googleIdTokens.result = GoogleIdTokenResult.Failure(NoCredentialException("No account"))

            authentication.linkAnonymousWithGoogle()

            verifyReported(
                authError("link_anonymous_with_google", "no_credential", "No account"),
                "link_with_google_failure",
                "No account",
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_failure", any()) }
        }

        @Test
        @DisplayName("reports a Google account that belongs to another user as credential_already_in_use")
        fun `reports a link refused by firebase`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            every { anonymousUser.linkWithCredential(any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_CREDENTIAL_ALREADY_IN_USE", "In use"))
            googleIdTokens.result = chosenAccount

            authentication.linkAnonymousWithGoogle()

            verifyReported(
                authError("link_anonymous_with_google", "credential_already_in_use", "In use"),
                "link_with_google_failure",
                "In use",
            )
        }

        @Test
        @DisplayName("reports a user who stopped being anonymous while the picker was open as not_anonymous")
        fun `reports the recheck after the picker`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            authentication.linkAnonymousWithGoogle()
            signInAs(Fixtures.mockFirebaseUser(uid = anonymousUser.uid))

            googleIdTokens.pendingRequest!!(chosenAccount)

            verifyReported(
                authError("link_anonymous_with_google", "not_anonymous", "Current user is not anonymous."),
                "link_with_google_failure",
                "Current user is not anonymous.",
            )
        }

        @ParameterizedTest(name = "anonymous: {0}")
        @ValueSource(booleans = [true, false])
        @DisplayName("reports another user signed in while the picker was open as user_mismatch and links nobody")
        fun `links only the user who asked`(otherIsAnonymous: Boolean) {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            signInAs(anonymousUser)
            authentication.linkAnonymousWithGoogle()
            val otherUser = Fixtures.mockFirebaseUser(uid = "uid-other", isAnonymous = otherIsAnonymous)
            every { otherUser.linkWithCredential(any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(otherUser))
            signInAs(otherUser)

            googleIdTokens.pendingRequest!!(chosenAccount)

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("link_anonymous_with_google", "user_mismatch", message),
                "link_with_google_failure",
                message,
            )
            verify(exactly = 0) { anonymousUser.linkWithCredential(any()) }
            verify(exactly = 0) { otherUser.linkWithCredential(any()) }
        }

        @Test
        @DisplayName("reports a user who signed out before the picker failed on the link as no_user")
        fun `reports no failed picker once the user signed out`() {
            signInAs(Fixtures.mockAnonymousFirebaseUser())
            authentication.linkAnonymousWithGoogle()
            signOutState()

            val cancelled = GetCredentialCancellationException("Cancelled")
            googleIdTokens.pendingRequest!!(GoogleIdTokenResult.Failure(cancelled))

            verifyReported(
                authError("link_anonymous_with_google", "no_user", "No user signed in."),
                "link_with_google_failure",
                "No user signed in.",
            )
        }

        @Test
        @DisplayName("reports another user signed in before Firebase answered the link as user_mismatch")
        fun `reports no link once another user signed in`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            val answer = linkUntilFirebaseAnswers(anonymousUser)
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            answer.onSuccess(Fixtures.mockAuthResult(anonymousUser))

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("link_anonymous_with_google", "user_mismatch", message),
                "link_with_google_failure",
                message,
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("link_with_google_success", any()) }
        }

        @Test
        @DisplayName("reports a user who signed out before Firebase answered the link as no_user")
        fun `reports no link once the user signed out`() {
            val anonymousUser = Fixtures.mockAnonymousFirebaseUser()
            val answer = linkUntilFirebaseAnswers(anonymousUser)
            signOutState()

            answer.onSuccess(Fixtures.mockAuthResult(anonymousUser))

            verifyReported(
                authError("link_anonymous_with_google", "no_user", "No user signed in."),
                "link_with_google_failure",
                "No user signed in.",
            )
            verify(exactly = 0) { mockPlugin.emitGodotSignal("link_with_google_success", any()) }
        }

        @ParameterizedTest(name = "another user signed in: {0}")
        @ValueSource(strings = ["ERROR_CREDENTIAL_ALREADY_IN_USE", "ERROR_USER_DISABLED"])
        @DisplayName("reports a link refused after another user signed in as user_mismatch, without its credential")
        fun `reports no refused link to another user`(firebaseCode: String) {
            val refusal = slot<OnFailureListener>()
            linkUntilFirebaseAnswers(Fixtures.mockAnonymousFirebaseUser(), refusal)
            signInAs(Fixtures.mockFirebaseUser(uid = "uid-other"))

            refusal.captured.onFailure(FirebaseAuthException(firebaseCode, "Refused"))

            val message = "The signed-in user changed before the call ended."
            verifyReported(
                authError("link_anonymous_with_google", "user_mismatch", message),
                "link_with_google_failure",
                message,
            )
            assertFalse(authentication.hasPendingCredential())
        }

        @Test
        @DisplayName("reports a link refused after the user signed out as no_user, without its credential")
        fun `reports no refused link once the user signed out`() {
            val refusal = slot<OnFailureListener>()
            linkUntilFirebaseAnswers(Fixtures.mockAnonymousFirebaseUser(), refusal)
            signOutState()

            refusal.captured.onFailure(FirebaseAuthException("ERROR_CREDENTIAL_ALREADY_IN_USE", "In use"))

            verifyReported(
                authError("link_anonymous_with_google", "no_user", "No user signed in."),
                "link_with_google_failure",
                "No user signed in.",
            )
            assertFalse(authentication.hasPendingCredential())
        }

        @ParameterizedTest(name = "signed out by Firebase: {0}")
        @CsvSource(
            "ERROR_USER_DISABLED, user_disabled",
            "ERROR_USER_NOT_FOUND, user_not_found",
            "ERROR_USER_TOKEN_EXPIRED, user_token_expired",
        )
        @DisplayName("reports a user whom Firebase signed out during the link with Firebase's code")
        fun `reports why the link signed the user out`(
            firebaseCode: String,
            code: String,
        ) {
            val refusal = slot<OnFailureListener>()
            linkUntilFirebaseAnswers(Fixtures.mockAnonymousFirebaseUser(), refusal)
            signOutState()

            refusal.captured.onFailure(FirebaseAuthException(firebaseCode, "Signed out"))

            verifyReported(
                authError("link_anonymous_with_google", code, "Signed out"),
                "link_with_google_failure",
                "Signed out",
            )
        }

        /** Starts a link of [user] that Firebase hasn't answered yet; returns what takes the answer. */
        private fun linkUntilFirebaseAnswers(
            user: FirebaseUser,
            refusal: CapturingSlot<OnFailureListener> = slot(),
        ): OnSuccessListener<AuthResult> {
            signInAs(user)
            val success = slot<OnSuccessListener<AuthResult>>()
            every { user.linkWithCredential(any()) } returns Fixtures.pendingTask(success, refusal)
            googleIdTokens.result = chosenAccount
            authentication.linkAnonymousWithGoogle()
            return success.captured
        }

        @Test
        @DisplayName("reports a failed verification email before email_verification_sent and auth_failure")
        fun `reports a failed send_verification_email`() {
            val user = mockk<FirebaseUser>()
            every { user.sendEmailVerification() } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_USER_TOKEN_EXPIRED", "Expired"))
            signInAs(user)

            authentication.sendVerificationEmail()

            verify(exactly = 1) { mockPlugin.emitGodotSignal("auth_error", any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("send_verification_email", "user_token_expired", "Expired"),
                )
                mockPlugin.emitGodotSignal("email_verification_sent", false)
                mockPlugin.emitGodotSignal("auth_failure", "Failed to send verification email: Expired")
            }
        }

        @Test
        @DisplayName("reports a failed password reset before password_reset_sent and auth_failure")
        fun `reports a failed send_password_reset_email`() {
            every { mockFirebaseAuth.sendPasswordResetEmail(any()) } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_INVALID_EMAIL", "Badly formatted"))

            authentication.sendPasswordResetEmail("bad")

            verify(exactly = 1) { mockPlugin.emitGodotSignal("auth_error", any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("send_password_reset_email", "invalid_email", "Badly formatted"),
                )
                mockPlugin.emitGodotSignal("password_reset_sent", false)
                mockPlugin.emitGodotSignal("auth_failure", "Failed to send password reset email: Badly formatted")
            }
        }

        @Test
        @DisplayName("reports a deletion that needs a recent sign-in before user_deleted and auth_failure")
        fun `reports a failed delete_current_user`() {
            val user = mockk<FirebaseUser>()
            every { user.delete() } returns
                Fixtures.failureTask(FirebaseAuthException("ERROR_REQUIRES_RECENT_LOGIN", "Sign in again"))
            signInAs(user)

            authentication.deleteCurrentUser()

            verify(exactly = 1) { mockPlugin.emitGodotSignal("auth_error", any()) }
            verifyOrder {
                mockPlugin.emitGodotSignal(
                    "auth_error",
                    authError("delete_current_user", "requires_recent_login", "Sign in again"),
                )
                mockPlugin.emitGodotSignal("user_deleted", false)
                mockPlugin.emitGodotSignal("auth_failure", "Delete failed: Sign in again")
            }
        }

        @Test
        @DisplayName("stays silent when calls succeed")
        fun `stays silent on success`() {
            val user = Fixtures.mockFirebaseUser()
            signInAs(user)
            every { mockFirebaseAuth.signInWithEmailAndPassword(any(), any()) } returns
                Fixtures.successTask(Fixtures.mockAuthResult(user))

            authentication.signIn("user@example.com", "password")
            authentication.signOut()

            verify(exactly = 0) { mockPlugin.emitGodotSignal("auth_error", any()) }
        }
    }

    // =========================================================================
    // authSignals()
    // =========================================================================

    @Nested
    @DisplayName("authSignals()")
    inner class AuthSignals {
        @Test
        @DisplayName("returns eleven signals")
        fun `returns 11 signals`() {
            assertTrue(authentication.authSignals().size == 11)
        }

        @Test
        @DisplayName("includes all expected signal names")
        fun `includes all expected signal names`() {
            val names = authentication.authSignals().map { it.name }.toSet()
            val expected =
                setOf(
                    "auth_success",
                    "auth_failure",
                    "link_with_google_success",
                    "link_with_google_failure",
                    "sign_out_success",
                    "password_reset_sent",
                    "email_verification_sent",
                    "user_deleted",
                    "auth_error",
                    "reauthenticate_success",
                    "reauthenticate_failure",
                )
            assertTrue(names.containsAll(expected)) {
                "Missing signals: ${expected - names}"
            }
        }
    }
}
