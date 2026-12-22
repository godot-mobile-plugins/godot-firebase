//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase.model

import org.godotengine.godot.Dictionary

/**
 * Failure of a Realtime Database operation, as exchanged with GDScript's `RealtimeDatabaseError`.
 */
class RealtimeDatabaseError(
    private val rawData: Dictionary = Dictionary(),
) {
    companion object {
        const val PATH_PROPERTY = "path"
        const val ERROR_PROPERTY = "error"
    }

    constructor(
        path: String,
        error: String,
    ) : this() {
        this.path = path
        this.error = error
    }

    // Path that the failed operation targeted
    var path: String
        get() = rawData[PATH_PROPERTY] as? String ?: ""
        set(value) {
            rawData[PATH_PROPERTY] = value
        }

    // Error message
    var error: String
        get() = rawData[ERROR_PROPERTY] as? String ?: ""
        set(value) {
            rawData[ERROR_PROPERTY] = value
        }

    fun getRawData(): Dictionary = rawData
}
