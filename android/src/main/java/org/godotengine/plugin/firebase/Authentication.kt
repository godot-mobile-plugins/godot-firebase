//
// © 2026-present Firebase Team https://github.com/firebase-team
//
package org.godotengine.plugin.firebase

import android.app.Activity
import android.util.Log
import com.google.firebase.Firebase
import com.google.firebase.auth.AuthCredential
import com.google.firebase.auth.EmailAuthProvider
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseAuthUserCollisionException
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.auth.auth
import org.godotengine.godot.Dictionary
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.plugin.firebase.model.FirebaseAuthError
import org.godotengine.plugin.firebase.model.GodotFirebaseUser

class Authentication(
    private val plugin: FirebasePlugin,
    private val googleIdTokens: GoogleIdTokenSource = CredentialManagerIdTokenSource(),
) {
    companion object {
        private const val TAG = "GodotFirebaseAuth"

        private const val SIGNAL_AUTH_SUCCESS = "auth_success"
        private const val SIGNAL_AUTH_FAILURE = "auth_failure"
        private const val SIGNAL_LINK_SUCCESS = "link_with_google_success"
        private const val SIGNAL_LINK_FAILURE = "link_with_google_failure"
        private const val SIGNAL_SIGN_OUT_SUCCESS = "sign_out_success"
        private const val SIGNAL_PASSWORD_RESET_SENT = "password_reset_sent"
        private const val SIGNAL_EMAIL_VERIFICATION_SENT = "email_verification_sent"
        private const val SIGNAL_USER_DELETED = "user_deleted"
        private const val SIGNAL_AUTH_ERROR = "auth_error"
        private const val SIGNAL_REAUTHENTICATE_SUCCESS = "reauthenticate_success"
        private const val SIGNAL_REAUTHENTICATE_FAILURE = "reauthenticate_failure"

        // An auth_error's operation: the name GDScript calls the method by
        private const val OPERATION_CREATE_USER = "create_user"
        private const val OPERATION_SIGN_IN = "sign_in"
        private const val OPERATION_SIGN_IN_WITH_GOOGLE = "sign_in_with_google"
        private const val OPERATION_SIGN_IN_ANONYMOUSLY = "sign_in_anonymously"
        private const val OPERATION_LINK_ANONYMOUS_WITH_GOOGLE = "link_anonymous_with_google"
        private const val OPERATION_REAUTHENTICATE_WITH_GOOGLE = "reauthenticate_with_google"
        private const val OPERATION_SIGN_IN_WITH_PENDING_CREDENTIAL = "sign_in_with_pending_credential"
        private const val OPERATION_SEND_VERIFICATION_EMAIL = "send_verification_email"
        private const val OPERATION_SEND_PASSWORD_RESET_EMAIL = "send_password_reset_email"
        private const val OPERATION_DELETE_CURRENT_USER = "delete_current_user"

        // Firebase names no provider for anonymous sign-in; is_provider_available takes this one.
        private const val PROVIDER_ANONYMOUS = "anonymous"

        // Firebase's library throws for an empty value instead of failing the call's task, and Godot
        // clears the exception, so the game would get no signal. The plugin refuses empty values
        // before that, with the codes that Firebase's iOS library gives them.
        private const val EMPTY_EMAIL = "The email address is empty."
        private const val EMPTY_PASSWORD = "The password is empty."
    }

    // Set on the main thread by init(); read by calls that arrive on Godot's render thread.
    @Volatile private var activity: Activity? = null

    @Volatile private var webClientId: String? = null
    private val auth: FirebaseAuth = Firebase.auth
    private val pendingCredential = PendingCredential()

    fun authSignals(): MutableSet<SignalInfo> {
        val signals: MutableSet<SignalInfo> = mutableSetOf()
        signals.add(SignalInfo(SIGNAL_AUTH_SUCCESS, Dictionary::class.java))
        signals.add(SignalInfo(SIGNAL_AUTH_FAILURE, String::class.java))
        signals.add(SignalInfo(SIGNAL_LINK_SUCCESS, Dictionary::class.java))
        signals.add(SignalInfo(SIGNAL_LINK_FAILURE, String::class.java))
        signals.add(SignalInfo(SIGNAL_SIGN_OUT_SUCCESS, Boolean::class.javaObjectType))
        signals.add(SignalInfo(SIGNAL_PASSWORD_RESET_SENT, Boolean::class.javaObjectType))
        signals.add(SignalInfo(SIGNAL_EMAIL_VERIFICATION_SENT, Boolean::class.javaObjectType))
        signals.add(SignalInfo(SIGNAL_USER_DELETED, Boolean::class.javaObjectType))
        signals.add(SignalInfo(SIGNAL_AUTH_ERROR, Dictionary::class.java))
        signals.add(SignalInfo(SIGNAL_REAUTHENTICATE_SUCCESS, Dictionary::class.java))
        signals.add(SignalInfo(SIGNAL_REAUTHENTICATE_FAILURE, String::class.java))
        return signals
    }

    fun init(activity: Activity) {
        this.activity = activity
        val resId = activity.resources.getIdentifier("default_web_client_id", "string", activity.packageName)

        if (resId == 0) {
            Log.e(TAG, "default_web_client_id not found in app resources.")
            return
        }

        val clientId = activity.getString(resId)
        if (clientId.isBlank()) {
            Log.e(TAG, "default_web_client_id is empty in the app resources.")
            return
        }

        webClientId = clientId
    }

    fun createUser(
        email: String,
        password: String,
    ) {
        Log.d(TAG, "Creating user with email: $email")
        if (password.isEmpty()) {
            Log.e(TAG, EMPTY_PASSWORD)
            fail(OPERATION_CREATE_USER, SIGNAL_AUTH_FAILURE, AuthErrorCodes.WEAK_PASSWORD, EMPTY_PASSWORD)
            return
        }
        if (email.isEmpty()) {
            Log.e(TAG, EMPTY_EMAIL)
            fail(OPERATION_CREATE_USER, SIGNAL_AUTH_FAILURE, AuthErrorCodes.INVALID_EMAIL, EMPTY_EMAIL)
            return
        }
        auth
            .createUserWithEmailAndPassword(email, password)
            .addOnSuccessListener {
                val godotUser = getCurrentFirebaseUser()
                if (godotUser == null) {
                    Log.e(TAG, "User creation succeeded but user is null.")
                    fail(
                        OPERATION_CREATE_USER,
                        SIGNAL_AUTH_FAILURE,
                        AuthErrorCodes.UNKNOWN,
                        "User creation succeeded but user is null.",
                    )
                    return@addOnSuccessListener
                }
                Log.d(TAG, "User created with email: $email")
                plugin.emitGodotSignal(SIGNAL_AUTH_SUCCESS, godotUser.getRawData())
            }.addOnFailureListener { e ->
                Log.d(TAG, "User creation failed", e)
                fail(OPERATION_CREATE_USER, SIGNAL_AUTH_FAILURE, e)
            }
    }

    fun linkAnonymousWithGoogle() {
        Log.d(TAG, "Linking anonymous user with Google.")
        val generation = pendingCredential.drop()
        val currentUser = auth.currentUser
        if (currentUser == null) {
            Log.e(TAG, "No user signed in.")
            fail(
                OPERATION_LINK_ANONYMOUS_WITH_GOOGLE,
                SIGNAL_LINK_FAILURE,
                AuthErrorCodes.NO_USER,
                "No user signed in.",
            )
            return
        }
        if (!currentUser.isAnonymous) {
            Log.d(TAG, "Current user is not anonymous (uid=${currentUser.uid}). Cannot link.")
            fail(
                OPERATION_LINK_ANONYMOUS_WITH_GOOGLE,
                SIGNAL_LINK_FAILURE,
                AuthErrorCodes.NOT_ANONYMOUS,
                "Current user is not anonymous.",
            )
            return
        }
        val uid = currentUser.uid
        requestGoogleIdToken(OPERATION_LINK_ANONYMOUS_WITH_GOOGLE, SIGNAL_LINK_FAILURE) { account ->
            linkWithGoogle(account.idToken, uid, generation)
        }
    }

    fun reauthenticateWithGoogle() {
        Log.d(TAG, "Re-authenticating with Google.")
        pendingCredential.drop()
        val uid = auth.currentUser?.uid
        if (uid == null) {
            Log.e(TAG, "No user signed in.")
            fail(
                OPERATION_REAUTHENTICATE_WITH_GOOGLE,
                SIGNAL_REAUTHENTICATE_FAILURE,
                AuthErrorCodes.NO_USER,
                "No user signed in.",
            )
            return
        }
        requestGoogleIdToken(OPERATION_REAUTHENTICATE_WITH_GOOGLE, SIGNAL_REAUTHENTICATE_FAILURE) { account ->
            reauthenticate(account, uid)
        }
    }

    fun hasPendingCredential(): Boolean = pendingCredential.isKeptFor(auth.currentUser?.uid)

    fun signInWithPendingCredential() {
        Log.d(TAG, "Signing in with the pending credential.")
        val credential = pendingCredential.takeFor(auth.currentUser?.uid)
        if (credential == null) {
            Log.e(TAG, "No pending credential.")
            fail(
                OPERATION_SIGN_IN_WITH_PENDING_CREDENTIAL,
                SIGNAL_AUTH_FAILURE,
                AuthErrorCodes.NO_PENDING_CREDENTIAL,
                "No pending credential.",
            )
            return
        }
        signInWithCredential(OPERATION_SIGN_IN_WITH_PENDING_CREDENTIAL, credential)
    }

    // Whether this app can sign in with the provider. Email and anonymous sign-in need no setup in
    // the app; a provider turned off in the Firebase console still fails with operation_not_allowed.
    fun isProviderAvailable(providerId: String): Boolean =
        when (providerId) {
            GoogleAuthProvider.PROVIDER_ID -> activity != null && webClientId != null
            EmailAuthProvider.PROVIDER_ID, PROVIDER_ANONYMOUS -> true
            else -> false
        }

    fun signIn(
        email: String,
        password: String,
    ) {
        Log.d(TAG, "Signing in with email: $email")
        if (password.isEmpty()) {
            Log.e(TAG, EMPTY_PASSWORD)
            fail(OPERATION_SIGN_IN, SIGNAL_AUTH_FAILURE, AuthErrorCodes.WRONG_PASSWORD, EMPTY_PASSWORD)
            return
        }
        if (email.isEmpty()) {
            Log.e(TAG, EMPTY_EMAIL)
            fail(OPERATION_SIGN_IN, SIGNAL_AUTH_FAILURE, AuthErrorCodes.INVALID_EMAIL, EMPTY_EMAIL)
            return
        }
        auth
            .signInWithEmailAndPassword(email, password)
            .addOnSuccessListener {
                val godotUser = getCurrentFirebaseUser()
                if (godotUser == null) {
                    Log.e(TAG, "Authentication succeeded but user is null.")
                    fail(
                        OPERATION_SIGN_IN,
                        SIGNAL_AUTH_FAILURE,
                        AuthErrorCodes.UNKNOWN,
                        "Authentication succeeded but user is null.",
                    )
                    return@addOnSuccessListener
                }
                Log.d(TAG, "Signed in with email: $email")
                plugin.emitGodotSignal(SIGNAL_AUTH_SUCCESS, godotUser.getRawData())
            }.addOnFailureListener { e ->
                Log.d(TAG, "Sign-in with email failed", e)
                fail(OPERATION_SIGN_IN, SIGNAL_AUTH_FAILURE, e)
            }
    }

    fun signInWithGoogle() {
        Log.d(TAG, "Signing in with Google.")
        pendingCredential.drop()
        requestGoogleIdToken(OPERATION_SIGN_IN_WITH_GOOGLE, SIGNAL_AUTH_FAILURE) { account ->
            val credential = GoogleAuthProvider.getCredential(account.idToken, null)
            signInWithCredential(OPERATION_SIGN_IN_WITH_GOOGLE, credential)
        }
    }

    fun signInAnonymously() {
        Log.d(TAG, "Signing in anonymously.")
        val currentUser = auth.currentUser
        if (currentUser != null) {
            Log.d(
                TAG,
                "User already signed in (uid=${currentUser.uid}, " +
                    "isAnonymous=${currentUser.isAnonymous}). Skipping anonymous sign-in.",
            )
            fail(
                OPERATION_SIGN_IN_ANONYMOUSLY,
                SIGNAL_AUTH_FAILURE,
                AuthErrorCodes.ALREADY_SIGNED_IN,
                "User is already signed in.",
            )
            return
        }
        auth
            .signInAnonymously()
            .addOnSuccessListener {
                val godotUser = getCurrentFirebaseUser()
                if (godotUser == null) {
                    Log.e(TAG, "Anonymous sign-in succeeded but user is null.")
                    fail(
                        OPERATION_SIGN_IN_ANONYMOUSLY,
                        SIGNAL_AUTH_FAILURE,
                        AuthErrorCodes.UNKNOWN,
                        "Anonymous sign-in succeeded but user is null.",
                    )
                    return@addOnSuccessListener
                }
                val uid = it.user?.uid
                Log.d(TAG, "Signed in anonymously as $uid")
                plugin.emitGodotSignal(SIGNAL_AUTH_SUCCESS, godotUser.getRawData())
            }.addOnFailureListener { e ->
                Log.d(TAG, "Anonymous sign-in failed", e)
                fail(OPERATION_SIGN_IN_ANONYMOUSLY, SIGNAL_AUTH_FAILURE, e)
            }
    }

    fun isSignedIn(): Boolean = auth.currentUser != null

    fun signOut() {
        Log.d(TAG, "Signing out.")
        pendingCredential.drop()
        auth.signOut()
        val activity = activity
        if (activity == null) {
            plugin.emitGodotSignal(SIGNAL_SIGN_OUT_SUCCESS, true)
            return
        }
        // Firebase has signed out at this point. Forgetting the Google account only stops the next
        // sign-in from reusing it silently, so a failure there is logged, not reported.
        activity.runOnUiThread {
            googleIdTokens.clearCredentialState(activity) { error ->
                if (error != null) {
                    Log.w(TAG, "Could not clear the Google credential state", error)
                }
                plugin.emitGodotSignal(SIGNAL_SIGN_OUT_SUCCESS, true)
            }
        }
    }

    fun sendVerificationEmail() {
        Log.d(TAG, "Sending verification email to user.")
        val currentUser = auth.currentUser
        if (currentUser == null) {
            Log.e(TAG, "No user signed in.")
            reportError(OPERATION_SEND_VERIFICATION_EMAIL, AuthErrorCodes.NO_USER, "No user signed in.")
            plugin.emitGodotSignal(SIGNAL_EMAIL_VERIFICATION_SENT, false)
            plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Failed to send verification email: No user signed in.")
            return
        }
        currentUser
            .sendEmailVerification()
            .addOnSuccessListener {
                Log.d(TAG, "Verification email sent.")
                plugin.emitGodotSignal(SIGNAL_EMAIL_VERIFICATION_SENT, true)
            }.addOnFailureListener { e ->
                Log.e(TAG, "Failed to send verification email", e)
                reportError(OPERATION_SEND_VERIFICATION_EMAIL, e)
                plugin.emitGodotSignal(SIGNAL_EMAIL_VERIFICATION_SENT, false)
                plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Failed to send verification email: ${e.message}")
            }
    }

    fun sendPasswordResetEmail(email: String) {
        Log.d(TAG, "Sending password reset email to: $email.")
        if (email.isEmpty()) {
            Log.e(TAG, EMPTY_EMAIL)
            reportError(OPERATION_SEND_PASSWORD_RESET_EMAIL, AuthErrorCodes.INVALID_EMAIL, EMPTY_EMAIL)
            plugin.emitGodotSignal(SIGNAL_PASSWORD_RESET_SENT, false)
            plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Failed to send password reset email: $EMPTY_EMAIL")
            return
        }
        auth
            .sendPasswordResetEmail(email)
            .addOnSuccessListener {
                Log.d(TAG, "Password reset email sent to $email.")
                plugin.emitGodotSignal(SIGNAL_PASSWORD_RESET_SENT, true)
            }.addOnFailureListener { e ->
                Log.e(TAG, "Password reset failed", e)
                reportError(OPERATION_SEND_PASSWORD_RESET_EMAIL, e)
                plugin.emitGodotSignal(SIGNAL_PASSWORD_RESET_SENT, false)
                plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Failed to send password reset email: ${e.message}")
            }
    }

    fun getCurrentUser(): Dictionary {
        Log.d(TAG, "Getting current user.")
        val user = getCurrentFirebaseUser()
        return user?.getRawData() ?: Dictionary()
    }

    fun deleteCurrentUser() {
        Log.d(TAG, "Deleting current user.")
        val currentUser = auth.currentUser
        if (currentUser == null) {
            Log.e(TAG, "No user signed in.")
            reportError(OPERATION_DELETE_CURRENT_USER, AuthErrorCodes.NO_USER, "No user signed in.")
            plugin.emitGodotSignal(SIGNAL_USER_DELETED, false)
            plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Delete failed: No user signed in.")
            return
        }
        currentUser
            .delete()
            .addOnSuccessListener {
                Log.d(TAG, "User deleted.")
                plugin.emitGodotSignal(SIGNAL_USER_DELETED, true)
            }.addOnFailureListener { e ->
                Log.e(TAG, "Failed to delete user", e)
                reportError(OPERATION_DELETE_CURRENT_USER, e)
                plugin.emitGodotSignal(SIGNAL_USER_DELETED, false)
                plugin.emitGodotSignal(SIGNAL_AUTH_FAILURE, "Delete failed: ${e.message}")
            }
    }

    private fun getCurrentFirebaseUser(): GodotFirebaseUser? {
        val user = auth.currentUser ?: return null
        return GodotFirebaseUser(user)
    }

    // auth_error goes out before a call's own failure signals, so a game that listens to both
    // has the code by the time the older signals arrive.
    private fun reportError(
        operation: String,
        code: String,
        message: String,
    ) {
        plugin.emitGodotSignal(SIGNAL_AUTH_ERROR, FirebaseAuthError(operation, code, message).getRawData())
    }

    private fun reportError(
        operation: String,
        error: Exception,
    ) = reportError(operation, AuthErrorCodes.of(error), error.message ?: "Unknown error")

    // Reports the failure on auth_error, then on the call's failure signal with the same message.
    private fun fail(
        operation: String,
        failureSignal: String,
        code: String,
        message: String,
    ) {
        reportError(operation, code, message)
        plugin.emitGodotSignal(failureSignal, message)
    }

    private fun fail(
        operation: String,
        failureSignal: String,
        error: Exception,
    ) = fail(operation, failureSignal, AuthErrorCodes.of(error), error.message ?: "Unknown error")

    // Each request carries its own continuation, so a link that fails can never turn the next
    // sign-in into a link.
    private fun requestGoogleIdToken(
        operation: String,
        failureSignal: String,
        onAccountChosen: (GoogleIdTokenResult.Token) -> Unit,
    ) {
        val activity = activity
        val webClientId = webClientId
        if (activity == null || webClientId == null) {
            Log.e(TAG, "Google Sign-In not configured: default_web_client_id or the activity is missing.")
            fail(operation, failureSignal, AuthErrorCodes.NOT_CONFIGURED, "Google Sign-In not initialized.")
            return
        }
        activity.runOnUiThread {
            googleIdTokens.requestIdToken(activity, webClientId) { result ->
                when (result) {
                    is GoogleIdTokenResult.Token -> {
                        onAccountChosen(result)
                    }

                    is GoogleIdTokenResult.Failure -> {
                        Log.w(TAG, "Google sign-in failed", result.error)
                        fail(operation, failureSignal, result.error)
                    }
                }
            }
        }
    }

    // The credential comes from Google: the account picker's, or the one a refused link kept.
    private fun signInWithCredential(
        operation: String,
        credential: AuthCredential,
    ) {
        auth
            .signInWithCredential(credential)
            .addOnSuccessListener { authResult ->
                val godotUser = getCurrentFirebaseUser()
                if (godotUser == null) {
                    Log.e(TAG, "Authentication with Google succeeded but user is null.")
                    fail(
                        operation,
                        SIGNAL_AUTH_FAILURE,
                        AuthErrorCodes.UNKNOWN,
                        "Authentication with Google succeeded but user is null.",
                    )
                    return@addOnSuccessListener
                }
                val uid = authResult.user?.uid
                Log.d(TAG, "signInWithCredential:success -> $uid")
                plugin.emitGodotSignal(SIGNAL_AUTH_SUCCESS, godotUser.getRawData())
            }.addOnFailureListener { e ->
                Log.w(TAG, "signInWithCredential:failure", e)
                fail(operation, SIGNAL_AUTH_FAILURE, e)
            }
    }

    // The user with this uid, who asked for a Google flow, if they are still signed in. Checked again
    // after the account picker and after Firebase's answer, because the game can sign out or sign
    // another user in during both. Reports the failure and returns null then: the chosen Google
    // account and Firebase's answer must reach only the user who asked.
    private fun userWhoAsked(
        uid: String,
        operation: String,
        failureSignal: String,
    ): FirebaseUser? {
        val currentUser = auth.currentUser
        if (currentUser == null) {
            Log.e(TAG, "The user signed out before the Google flow ended.")
            fail(operation, failureSignal, AuthErrorCodes.NO_USER, "No user signed in.")
            return null
        }
        if (currentUser.uid != uid) {
            Log.e(TAG, "Another user signed in before the Google flow ended.")
            fail(
                operation,
                failureSignal,
                AuthErrorCodes.USER_MISMATCH,
                "The signed-in user changed before the call ended.",
            )
            return null
        }
        return currentUser
    }

    // Whether Firebase's refusal still concerns the user who asked for the Google flow. It doesn't once
    // they signed out or another user signed in: userWhoAsked reports that instead. It does when
    // Firebase's library signed the user out because of it: the refusal says why nobody is signed in.
    // The library signs out whoever is signed in by then, even when that isn't the user who asked.
    private fun concernsUserWhoAsked(
        refusal: Exception,
        uid: String,
        operation: String,
        failureSignal: String,
    ): Boolean {
        val signedOutByFirebase = auth.currentUser == null && AuthErrorCodes.signsUserOut(refusal)
        return signedOutByFirebase || userWhoAsked(uid, operation, failureSignal) != null
    }

    private fun reauthenticate(
        account: GoogleIdTokenResult.Token,
        uid: String,
    ) {
        val currentUser =
            userWhoAsked(uid, OPERATION_REAUTHENTICATE_WITH_GOOGLE, SIGNAL_REAUTHENTICATE_FAILURE) ?: return
        if (currentUser.googleAccountId() != null) {
            reauthenticateIfLinked(currentUser, account)
            return
        }
        // No Google account is known here, but one may have been linked on another device since the
        // user was last loaded. Only this case reloads, because a reload signs out a user whose
        // sign-in has expired, while re-authenticating with their own account would renew it. The
        // price, once the known account was unlinked or replaced elsewhere: a new one is refused as
        // USER_MISMATCH until the next sign-in, and the old one still reaches Firebase.
        currentUser
            .reload()
            .addOnSuccessListener {
                val reloadedUser =
                    userWhoAsked(uid, OPERATION_REAUTHENTICATE_WITH_GOOGLE, SIGNAL_REAUTHENTICATE_FAILURE)
                        ?: return@addOnSuccessListener
                reauthenticateIfLinked(reloadedUser, account)
            }.addOnFailureListener { e ->
                Log.w(TAG, "reload:failure", e)
                failReauthentication(uid, e)
            }
    }

    // Only the Google account last known as the user's reaches Firebase. When no user of this app has
    // the chosen account, Firebase's library takes the signed-in user for deleted and signs them out,
    // although they only chose the wrong account. That still happens with an account that was
    // unlinked from them elsewhere since they were last loaded.
    private fun reauthenticateIfLinked(
        currentUser: FirebaseUser,
        account: GoogleIdTokenResult.Token,
    ) {
        if (currentUser.googleAccountId() != account.accountId) {
            Log.w(TAG, "The chosen Google account isn't linked to the user.")
            fail(
                OPERATION_REAUTHENTICATE_WITH_GOOGLE,
                SIGNAL_REAUTHENTICATE_FAILURE,
                AuthErrorCodes.USER_MISMATCH,
                "The chosen Google account isn't linked to the signed-in user.",
            )
            return
        }
        val uid = currentUser.uid
        currentUser
            .reauthenticate(GoogleAuthProvider.getCredential(account.idToken, null))
            .addOnSuccessListener {
                val user =
                    userWhoAsked(uid, OPERATION_REAUTHENTICATE_WITH_GOOGLE, SIGNAL_REAUTHENTICATE_FAILURE)
                        ?: return@addOnSuccessListener
                Log.d(TAG, "reauthenticate:success")
                plugin.emitGodotSignal(SIGNAL_REAUTHENTICATE_SUCCESS, GodotFirebaseUser(user).getRawData())
            }.addOnFailureListener { e ->
                Log.w(TAG, "reauthenticate:failure", e)
                failReauthentication(uid, e)
            }
    }

    private fun failReauthentication(
        uid: String,
        refusal: Exception,
    ) {
        val operation = OPERATION_REAUTHENTICATE_WITH_GOOGLE
        if (concernsUserWhoAsked(refusal, uid, operation, SIGNAL_REAUTHENTICATE_FAILURE)) {
            fail(operation, SIGNAL_REAUTHENTICATE_FAILURE, refusal)
        }
    }

    // The ID of the user's Google account: Firebase links one at most. It lists the ID alone, but
    // writes it as an address in other answers: https://accounts.google.com/<ID>.
    private fun FirebaseUser.googleAccountId(): String? =
        providerData
            .firstOrNull { it.providerId == GoogleAuthProvider.PROVIDER_ID }
            ?.uid
            ?.substringAfterLast('/')

    private fun linkWithGoogle(
        idToken: String,
        uid: String,
        generation: Int,
    ) {
        val currentUser = userWhoAsked(uid, OPERATION_LINK_ANONYMOUS_WITH_GOOGLE, SIGNAL_LINK_FAILURE) ?: return
        if (!currentUser.isAnonymous) {
            Log.e(TAG, "The user is no longer anonymous during linkWithGoogle.")
            fail(
                OPERATION_LINK_ANONYMOUS_WITH_GOOGLE,
                SIGNAL_LINK_FAILURE,
                AuthErrorCodes.NOT_ANONYMOUS,
                "Current user is not anonymous.",
            )
            return
        }
        val credential = GoogleAuthProvider.getCredential(idToken, null)
        currentUser
            .linkWithCredential(credential)
            .addOnSuccessListener {
                val user =
                    userWhoAsked(uid, OPERATION_LINK_ANONYMOUS_WITH_GOOGLE, SIGNAL_LINK_FAILURE)
                        ?: return@addOnSuccessListener
                Log.d(TAG, "linkWithCredential:success -> $uid")
                plugin.emitGodotSignal(SIGNAL_LINK_SUCCESS, GodotFirebaseUser(user).getRawData())
            }.addOnFailureListener { e ->
                Log.w(TAG, "linkWithCredential:failure", e)
                if (!concernsUserWhoAsked(e, uid, OPERATION_LINK_ANONYMOUS_WITH_GOOGLE, SIGNAL_LINK_FAILURE)) {
                    return@addOnFailureListener
                }
                // Kept before the failure goes out, so a game that hears it can already ask for it.
                if (AuthErrorCodes.of(e) == AuthErrorCodes.CREDENTIAL_ALREADY_IN_USE) {
                    val refused = (e as? FirebaseAuthUserCollisionException)?.updatedCredential ?: credential
                    pendingCredential.keep(generation, refused, uid)
                }
                fail(OPERATION_LINK_ANONYMOUS_WITH_GOOGLE, SIGNAL_LINK_FAILURE, e)
            }
    }

    /**
     * The Google credential of a link that failed with credential_already_in_use, which
     * sign_in_with_pending_credential signs in with. Each sign-out and each new Google flow drops it
     * and starts a new generation, so a link answered late can't bring back what they dropped.
     * Another user can sign in without dropping it, e.g. with an email address, and must not end up in
     * that Google account. So it is kept with the uid of the user who asked for the link.
     * GDScript calls on Godot's render thread and the link answers on the UI thread, hence the lock.
     */
    private class PendingCredential {
        private var credential: AuthCredential? = null
        private var uid: String? = null
        private var generation = 0

        @Synchronized
        fun drop(): Int {
            credential = null
            return ++generation
        }

        @Synchronized
        fun keep(
            generation: Int,
            credential: AuthCredential,
            uid: String,
        ) {
            if (generation == this.generation) {
                this.credential = credential
                this.uid = uid
            }
        }

        @Synchronized
        fun takeFor(currentUid: String?): AuthCredential? {
            if (!isKeptFor(currentUid)) {
                return null
            }
            return credential.also { credential = null }
        }

        // With nobody signed in it is kept too: a game can delete the anonymous user before it switches.
        @Synchronized
        fun isKeptFor(currentUid: String?): Boolean = credential != null && (currentUid == null || currentUid == uid)
    }
}
