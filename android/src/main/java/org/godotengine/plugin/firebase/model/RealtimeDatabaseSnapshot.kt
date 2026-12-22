//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase.model

import org.godotengine.godot.Dictionary

/**
 * Value at a Realtime Database location, as exchanged with GDScript's `RealtimeDatabaseSnapshot`.
 *
 * Also used for requests coming from GDScript: `set_value` / `push_value` / `update_children`
 * receive the path and the value to write in this shape.
 */
class RealtimeDatabaseSnapshot(
    private val rawData: Dictionary = Dictionary(),
) {
    companion object {
        const val PATH_PROPERTY = "path"
        const val KEY_PROPERTY = "key"
        const val VALUE_PROPERTY = "value"
        const val EXISTS_PROPERTY = "exists"
    }

    constructor(
        path: String,
        key: String?,
        value: Any?,
        exists: Boolean,
    ) : this() {
        this.path = path
        this.key = key ?: ""
        this.value = value
        this.exists = exists
    }

    // Location path relative to the database root
    var path: String
        get() = rawData[PATH_PROPERTY] as? String ?: ""
        set(value) {
            rawData[PATH_PROPERTY] = value
        }

    // Last path segment, or the generated key of a pushed child
    var key: String
        get() = rawData[KEY_PROPERTY] as? String ?: ""
        set(value) {
            rawData[KEY_PROPERTY] = value
        }

    // Value at the location (Godot-compatible types)
    var value: Any?
        get() = rawData[VALUE_PROPERTY]
        set(value) {
            rawData[VALUE_PROPERTY] = value
        }

    // Whether data exists at the location
    var exists: Boolean
        get() = rawData[EXISTS_PROPERTY] as? Boolean ?: false
        set(value) {
            rawData[EXISTS_PROPERTY] = value
        }

    fun getRawData(): Dictionary = rawData
}
