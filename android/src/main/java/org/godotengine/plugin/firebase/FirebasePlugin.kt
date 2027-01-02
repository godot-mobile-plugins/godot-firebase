//
// © 2026-present Firebase Team https://github.com/firebase-team
//
package org.godotengine.plugin.firebase

import android.app.Activity
import android.util.Log
import android.view.View
import org.godotengine.godot.Dictionary
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

import org.godotengine.plugin.firebase.model.FirestoreDocument
import org.godotengine.plugin.firebase.model.RealtimeDatabaseSnapshot


/**
 * Godot Android plugin entry point.
 *
 * Notes for plugin authors targeting Godot 4.8+:
 * - Lifecycle: `onMainCreate`, `onMain*` and the activity callbacks run on the host (UI) thread;
 *   `onGodotSetupCompleted`, `onGodotMainLoopStarted` and `onGodotTerminating` run on the render
 *   thread. Use `runOnHostThread` / `runOnRenderThread` to switch.
 * - `Godot.alert()` (and `OS.alert()` from GDScript) now blocks the render thread until the dialog
 *   is dismissed. Do not call it from the render thread, and expect frame rendering to pause while
 *   it is shown.
 * - Remote dependencies returned by the editor plugin's `_get_android_dependencies()` are resolved
 *   inside the export project's `fusedDepsLib` module (com.android.fused-library), not in the app
 *   module. Only `platform()` / `enforcedPlatform()` entries stay in the app module.
 * - With the "gradle_build/minification" export option, R8 keeps every GodotPlugin subclass and
 *   every `@UsedByGodot` member. Anything else reached via reflection needs a rule in
 *   `android/config/consumer-rules.pro`.
 */
class FirebasePlugin(
    godot: Godot,
) : GodotPlugin(godot) {
    companion object {
        private const val TAG = "FirebasePlugin"
    }

    override fun getPluginName(): String = TAG

    private val auth = Authentication(this)
    private val firestore = Firestore(this)
    private val database = RealtimeDatabase(this)

    override fun onMainCreate(activity: Activity?): View? {
        val act = activity ?: getActivity()
        act?.let { auth.init(it) }
                return super.onMainCreate(activity)
    }

    override fun getPluginSignals(): MutableSet<SignalInfo> {
        val signals: MutableSet<SignalInfo> = mutableSetOf()
        signals.addAll(auth.authSignals())
        signals.addAll(firestore.firestoreSignals())
        signals.addAll(database.databaseSignals())
        Log.d(TAG, "Registering ${signals.size} signals")
                return signals
    }

    fun emitGodotSignal(signalName: String, vararg args: Any?) {
        getGodot().runOnRenderThread {
            emitSignal(signalName, *args)
        }
    }


    /**
     * Authentication
     */

    @UsedByGodot
            fun create_user(email: String, password: String) = auth.createUser(email, password)

    @UsedByGodot
            fun link_anonymous_with_google() = auth.linkAnonymousWithGoogle()

    @UsedByGodot
            fun reauthenticate_with_google() = auth.reauthenticateWithGoogle()

    @UsedByGodot
            fun has_pending_credential() = auth.hasPendingCredential()

    @UsedByGodot
            fun sign_in_with_pending_credential() = auth.signInWithPendingCredential()

    @UsedByGodot
            fun is_provider_available(providerId: String) = auth.isProviderAvailable(providerId)

    @UsedByGodot
            fun sign_in(
        email: String,
        password: String,
    ) = auth.signIn(email, password)

    @UsedByGodot
            fun sign_in_with_google() = auth.signInWithGoogle()

    @UsedByGodot
            fun sign_in_anonymously() = auth.signInAnonymously()

    @UsedByGodot
            fun is_signed_in() = auth.isSignedIn()

    @UsedByGodot
            fun sign_out() = auth.signOut()

    @UsedByGodot
            fun send_verification_email() = auth.sendVerificationEmail()

    @UsedByGodot
            fun send_password_reset_email(email: String) = auth.sendPasswordResetEmail(email)

    @UsedByGodot
            fun get_current_user() = auth.getCurrentUser()

    @UsedByGodot
            fun delete_current_user() = auth.deleteCurrentUser()


    /**
     * Firestore
     */

    @UsedByGodot
            fun add_document(document: Dictionary) = firestore.addDocument(FirestoreDocument(document))

    @UsedByGodot
            fun set_document(document: Dictionary, merge: Boolean = false) =
                firestore.setDocument(FirestoreDocument(document), merge)

    @UsedByGodot
            fun get_document(collection: String, documentId: String) = firestore.getDocument(collection, documentId)

    @UsedByGodot
            fun update_document(document: Dictionary) = firestore.updateDocument(FirestoreDocument(document))

    @UsedByGodot
            fun delete_document(collection: String, documentId: String) = firestore.deleteDocument(collection,
                        documentId)

    @UsedByGodot
            fun get_collection(collection: String) = firestore.getCollection(collection)

    @UsedByGodot
            fun run_query(requestId: String, collection: String, queryJson: String) =
                firestore.runQuery(requestId, collection, queryJson)

    @UsedByGodot
            fun run_count(requestId: String, collection: String, queryJson: String) =
                firestore.runCount(requestId, collection, queryJson)

    @UsedByGodot
            fun track_document(collection: String, documentId: String) = firestore.trackDocument(collection, documentId)

    @UsedByGodot
            fun stop_tracking_document(collection: String, documentId: String) =
                firestore.stopTrackingDocument(collection, documentId)


    /**
     * Realtime Database
     */

    @UsedByGodot
    fun database_set_value(request: Dictionary) = database.setValue(RealtimeDatabaseSnapshot(request))

    @UsedByGodot
    fun database_push_value(request: Dictionary) = database.pushValue(RealtimeDatabaseSnapshot(request))

    @UsedByGodot
    fun database_update_children(request: Dictionary) = database.updateChildren(RealtimeDatabaseSnapshot(request))

    @UsedByGodot
    fun database_get_value(path: String) = database.getValue(path)

    @UsedByGodot
    fun database_remove_value(path: String) = database.removeValue(path)

    @UsedByGodot
    fun database_track_value(path: String) = database.trackValue(path)

    @UsedByGodot
    fun database_stop_tracking_value(path: String) = database.stopTrackingValue(path)
}
