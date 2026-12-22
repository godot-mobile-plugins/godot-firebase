//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import android.util.Log
import com.google.firebase.Firebase
import com.google.firebase.database.DataSnapshot
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.DatabaseReference
import com.google.firebase.database.ValueEventListener
import com.google.firebase.database.database
import org.godotengine.godot.Dictionary
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.plugin.firebase.model.RealtimeDatabaseError
import org.godotengine.plugin.firebase.model.RealtimeDatabaseSnapshot

/**
 * Firebase Realtime Database operations, bridged to Godot signals.
 *
 * Every operation addresses a location by its path relative to the database root ("" or "/" is the
 * root). Results are emitted as [RealtimeDatabaseSnapshot] dictionaries and failures as
 * [RealtimeDatabaseError] dictionaries.
 */
class RealtimeDatabase(
    private val plugin: FirebasePlugin,
) {
    companion object {
        private const val TAG = "GodotRealtimeDatabase"

        const val SIGNAL_VALUE_WRITTEN = "database_value_written"
        const val SIGNAL_WRITE_FAILED = "database_write_failed"
        const val SIGNAL_CHILDREN_UPDATED = "database_children_updated"
        const val SIGNAL_UPDATE_FAILED = "database_update_failed"
        const val SIGNAL_VALUE_REMOVED = "database_value_removed"
        const val SIGNAL_REMOVE_FAILED = "database_remove_failed"
        const val SIGNAL_VALUE_QUERY_COMPLETED = "database_value_query_completed"
        const val SIGNAL_VALUE_QUERY_FAILED = "database_value_query_failed"
        const val SIGNAL_VALUE_CHANGED = "database_value_changed"
        const val SIGNAL_TRACKING_FAILED = "database_tracking_failed"

        private val SIGNAL_NAMES =
            listOf(
                SIGNAL_VALUE_WRITTEN,
                SIGNAL_WRITE_FAILED,
                SIGNAL_CHILDREN_UPDATED,
                SIGNAL_UPDATE_FAILED,
                SIGNAL_VALUE_REMOVED,
                SIGNAL_REMOVE_FAILED,
                SIGNAL_VALUE_QUERY_COMPLETED,
                SIGNAL_VALUE_QUERY_FAILED,
                SIGNAL_VALUE_CHANGED,
                SIGNAL_TRACKING_FAILED,
            )

        /** Removes leading and trailing slashes, so "/players/alice/" and "players/alice" match. */
        internal fun normalizePath(path: String): String = path.trim('/')

        /**
         * Converts a value received from Godot into a type the Realtime Database accepts: Godot
         * arrays and packed arrays become lists, dictionaries become string-keyed maps, and
         * integers and floats are widened to Long and Double.
         */
        internal fun toDatabaseValue(value: Any?): Any? =
            when (value) {
                null, is Boolean, is String, is Long, is Double -> {
                    value
                }

                is Int -> {
                    value.toLong()
                }

                is Short -> {
                    value.toLong()
                }

                is Byte -> {
                    value.toLong()
                }

                is Float -> {
                    value.toDouble()
                }

                is Map<*, *> -> {
                    val map = HashMap<String, Any?>()
                    value.forEach { (k, v) -> if (k != null) map[k.toString()] = toDatabaseValue(v) }
                    map
                }

                is Array<*> -> {
                    value.map { toDatabaseValue(it) }
                }

                is Collection<*> -> {
                    value.map { toDatabaseValue(it) }
                }

                is IntArray -> {
                    value.map { it.toLong() }
                }

                is LongArray -> {
                    value.toList()
                }

                is ByteArray -> {
                    value.map { it.toLong() }
                }

                is FloatArray -> {
                    value.map { it.toDouble() }
                }

                is DoubleArray -> {
                    value.toList()
                }

                is BooleanArray -> {
                    value.toList()
                }

                else -> {
                    value.toString()
                }
            }

        /** Converts a value read from the Realtime Database into a type Godot can receive. */
        internal fun toGodotValue(value: Any?): Any? =
            when (value) {
                is Map<*, *> -> {
                    val dict = Dictionary()
                    value.forEach { (k, v) -> if (k != null) dict[k.toString()] = toGodotValue(v) }
                    dict
                }

                is List<*> -> {
                    value.map { toGodotValue(it) }.toTypedArray()
                }

                else -> {
                    value
                }
            }
    }

    private val database by lazy { Firebase.database }
    private val listeners: MutableMap<String, Pair<DatabaseReference, ValueEventListener>> = mutableMapOf()

    fun databaseSignals(): MutableSet<SignalInfo> =
        SIGNAL_NAMES
            .map {
                SignalInfo(it, Dictionary::class.java)
            }.toMutableSet()

    fun setValue(request: RealtimeDatabaseSnapshot) {
        val path = normalizePath(request.path)
        val value = request.value
        Log.d(TAG, "Setting value at '$path'")
        withReference(path, SIGNAL_WRITE_FAILED) { ref ->
            ref
                .setValue(toDatabaseValue(value))
                .addOnSuccessListener {
                    plugin.emitGodotSignal(
                        SIGNAL_VALUE_WRITTEN,
                        RealtimeDatabaseSnapshot(path, ref.key, value, value != null).getRawData(),
                    )
                }.addOnFailureListener { e -> emitError(SIGNAL_WRITE_FAILED, path, e) }
        }
    }

    fun pushValue(request: RealtimeDatabaseSnapshot) {
        val parentPath = normalizePath(request.path)
        val value = request.value
        Log.d(TAG, "Pushing value under '$parentPath'")
        withReference(parentPath, SIGNAL_WRITE_FAILED) { parent ->
            val ref = parent.push()
            val key = ref.key ?: ""
            val path = if (parentPath.isEmpty()) key else "$parentPath/$key"
            ref
                .setValue(toDatabaseValue(value))
                .addOnSuccessListener {
                    plugin.emitGodotSignal(
                        SIGNAL_VALUE_WRITTEN,
                        RealtimeDatabaseSnapshot(path, key, value, value != null).getRawData(),
                    )
                }.addOnFailureListener { e -> emitError(SIGNAL_WRITE_FAILED, path, e) }
        }
    }

    fun updateChildren(request: RealtimeDatabaseSnapshot) {
        val path = normalizePath(request.path)
        val values = request.value as? Map<*, *>
        if (values == null) {
            emitError(SIGNAL_UPDATE_FAILED, path, "update_children requires a Dictionary of values")
            return
        }
        Log.d(TAG, "Updating ${values.size} children of '$path'")
        @Suppress("UNCHECKED_CAST")
        val updates = toDatabaseValue(values) as Map<String, Any?>
        withReference(path, SIGNAL_UPDATE_FAILED) { ref ->
            ref
                .updateChildren(updates)
                .addOnSuccessListener {
                    plugin.emitGodotSignal(
                        SIGNAL_CHILDREN_UPDATED,
                        RealtimeDatabaseSnapshot(path, ref.key, values, true).getRawData(),
                    )
                }.addOnFailureListener { e -> emitError(SIGNAL_UPDATE_FAILED, path, e) }
        }
    }

    fun getValue(rawPath: String) {
        val path = normalizePath(rawPath)
        Log.d(TAG, "Getting value at '$path'")
        withReference(path, SIGNAL_VALUE_QUERY_FAILED) { ref ->
            ref
                .get()
                .addOnSuccessListener { snapshot ->
                    plugin.emitGodotSignal(SIGNAL_VALUE_QUERY_COMPLETED, toSnapshotData(path, snapshot))
                }.addOnFailureListener { e -> emitError(SIGNAL_VALUE_QUERY_FAILED, path, e) }
        }
    }

    fun removeValue(rawPath: String) {
        val path = normalizePath(rawPath)
        Log.d(TAG, "Removing value at '$path'")
        withReference(path, SIGNAL_REMOVE_FAILED) { ref ->
            ref
                .removeValue()
                .addOnSuccessListener {
                    plugin.emitGodotSignal(
                        SIGNAL_VALUE_REMOVED,
                        RealtimeDatabaseSnapshot(path, ref.key, null, false).getRawData(),
                    )
                }.addOnFailureListener { e -> emitError(SIGNAL_REMOVE_FAILED, path, e) }
        }
    }

    fun trackValue(rawPath: String) {
        val path = normalizePath(rawPath)
        if (listeners.containsKey(path)) {
            Log.d(TAG, "'$path' is already tracked")
            return
        }
        Log.d(TAG, "Tracking '$path'")
        withReference(path, SIGNAL_TRACKING_FAILED) { ref ->
            val listener =
                object : ValueEventListener {
                    override fun onDataChange(snapshot: DataSnapshot) {
                        plugin.emitGodotSignal(SIGNAL_VALUE_CHANGED, toSnapshotData(path, snapshot))
                    }

                    override fun onCancelled(error: DatabaseError) {
                        Log.e(TAG, "Tracking of '$path' cancelled: ${error.message}")
                        listeners.remove(path)
                        emitError(SIGNAL_TRACKING_FAILED, path, error.message)
                    }
                }
            listeners[path] = ref to listener
            ref.addValueEventListener(listener)
        }
    }

    fun stopTrackingValue(rawPath: String) {
        val path = normalizePath(rawPath)
        listeners.remove(path)?.let { (ref, listener) ->
            ref.removeEventListener(listener)
            Log.d(TAG, "Stopped tracking '$path'")
        }
    }

    private fun reference(path: String): DatabaseReference =
        if (path.isEmpty()) database.reference else database.getReference(path)

    /** Resolves [path] and runs [block], emitting [failureSignal] if the path or database is unusable. */
    private inline fun withReference(
        path: String,
        failureSignal: String,
        block: (DatabaseReference) -> Unit,
    ) {
        val ref =
            try {
                reference(path)
            } catch (e: Exception) {
                emitError(failureSignal, path, e)
                return
            }
        block(ref)
    }

    private fun toSnapshotData(
        path: String,
        snapshot: DataSnapshot,
    ): Dictionary =
        RealtimeDatabaseSnapshot(path, snapshot.key, toGodotValue(snapshot.value), snapshot.exists()).getRawData()

    private fun emitError(
        signal: String,
        path: String,
        e: Exception,
    ) {
        Log.e(TAG, "Realtime Database operation on '$path' failed", e)
        emitError(signal, path, e.message ?: "Unknown error")
    }

    private fun emitError(
        signal: String,
        path: String,
        message: String,
    ) {
        plugin.emitGodotSignal(signal, RealtimeDatabaseError(path, message).getRawData())
    }
}
