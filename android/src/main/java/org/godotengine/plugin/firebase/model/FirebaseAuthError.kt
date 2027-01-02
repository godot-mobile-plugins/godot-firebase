//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase.model

import org.godotengine.godot.Dictionary

/**
 * Failure of an authentication call, as exchanged with GDScript's `FirebaseAuthError`.
 */
class FirebaseAuthError(
    private val rawData: Dictionary = Dictionary(),
) {
    companion object {
        const val OPERATION_PROPERTY = "operation"
        const val CODE_PROPERTY = "code"
        const val MESSAGE_PROPERTY = "message"
    }

    constructor(
        operation: String,
        code: String,
        message: String,
    ) : this() {
        this.operation = operation
        this.code = code
        this.message = message
    }

    // Name of the FirebaseAuth method that failed, as GDScript calls it
    var operation: String
        get() = rawData[OPERATION_PROPERTY] as? String ?: ""
        set(value) {
            rawData[OPERATION_PROPERTY] = value
        }

    // One of the AuthErrorCodes values, the same on Android and iOS
    var code: String
        get() = rawData[CODE_PROPERTY] as? String ?: ""
        set(value) {
            rawData[CODE_PROPERTY] = value
        }

    // The native error's own text: for logs, as it differs between platforms and SDK versions
    var message: String
        get() = rawData[MESSAGE_PROPERTY] as? String ?: ""
        set(value) {
            rawData[MESSAGE_PROPERTY] = value
        }

    fun getRawData(): Dictionary = rawData
}
