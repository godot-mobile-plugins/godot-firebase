//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import org.godotengine.godot.Dictionary
import org.godotengine.plugin.firebase.model.RealtimeDatabaseError
import org.godotengine.plugin.firebase.model.RealtimeDatabaseSnapshot
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

@DisplayName("Realtime Database models")
class RealtimeDatabaseModelTest {
    @Test
    fun `snapshot constructor stores every field under the GDScript keys`() {
        val data = RealtimeDatabaseSnapshot("players/alice", "alice", 3L, true).getRawData()

        assertEquals("players/alice", data["path"])
        assertEquals("alice", data["key"])
        assertEquals(3L, data["value"])
        assertEquals(true, data["exists"])
    }

    @Test
    fun `snapshot uses an empty key for the root`() {
        assertEquals("", RealtimeDatabaseSnapshot("", null, null, false).key)
    }

    @Test
    fun `snapshot wraps an existing dictionary without copying`() {
        val raw = Dictionary().apply { this["path"] = "a" }
        val snapshot = RealtimeDatabaseSnapshot(raw)

        assertSame(raw, snapshot.getRawData())
        assertEquals("a", snapshot.path)
    }

    @Test
    fun `snapshot defaults are empty when fields are missing`() {
        val snapshot = RealtimeDatabaseSnapshot()

        assertEquals("", snapshot.path)
        assertEquals("", snapshot.key)
        assertNull(snapshot.value)
        assertFalse(snapshot.exists)
    }

    @Test
    fun `error stores path and message`() {
        val error = RealtimeDatabaseError("players/alice", "Permission denied")

        assertEquals("players/alice", error.getRawData()["path"])
        assertEquals("Permission denied", error.getRawData()["error"])
        assertTrue(RealtimeDatabaseError().error.isEmpty())
    }
}
