//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import com.google.firebase.FirebaseApp
import com.google.firebase.database.DataSnapshot
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.DatabaseException
import com.google.firebase.database.DatabaseReference
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ValueEventListener
import io.mockk.clearAllMocks
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import io.mockk.slot
import io.mockk.unmockkAll
import io.mockk.verify
import org.godotengine.godot.Dictionary
import org.godotengine.plugin.firebase.fixtures.Fixtures
import org.godotengine.plugin.firebase.model.RealtimeDatabaseSnapshot
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test

/**
 * Unit tests for [RealtimeDatabase].
 *
 * [FirebaseDatabase.getInstance] is intercepted with [mockkStatic] so that the lazy
 * `Firebase.database` property resolves to a mock; tasks complete synchronously through the
 * helpers in [Fixtures].
 */
@DisplayName("RealtimeDatabase")
class RealtimeDatabaseTest {
    private lateinit var mockPlugin: FirebasePlugin
    private lateinit var mockDatabase: FirebaseDatabase
    private lateinit var mockRef: DatabaseReference
    private lateinit var databaseUnderTest: RealtimeDatabase

    @BeforeEach
    fun setUp() {
        mockkStatic(FirebaseApp::class)
        mockkStatic(FirebaseDatabase::class)
        every { FirebaseApp.getInstance() } returns mockk(relaxed = true)

        mockDatabase = mockk(relaxed = true)
        every { FirebaseDatabase.getInstance() } returns mockDatabase

        mockRef = mockk(relaxed = true)
        every { mockRef.key } returns "alice"
        every { mockDatabase.getReference(any<String>()) } returns mockRef
        every { mockDatabase.reference } returns mockRef

        mockPlugin = mockk(relaxed = true)
        databaseUnderTest = RealtimeDatabase(mockPlugin)
    }

    @AfterEach
    fun tearDown() {
        unmockkAll()
        clearAllMocks()
    }

    private fun request(
        path: String,
        value: Any?,
    ): RealtimeDatabaseSnapshot =
        RealtimeDatabaseSnapshot(
            Dictionary().apply {
                this[RealtimeDatabaseSnapshot.PATH_PROPERTY] = path
                this[RealtimeDatabaseSnapshot.VALUE_PROPERTY] = value
            },
        )

    /** Returns the dictionary of the only emission of [signal]. */
    private fun emitted(signal: String): Dictionary {
        val data = slot<Any>()
        verify(exactly = 1) { mockPlugin.emitGodotSignal(signal, capture(data)) }
        return data.captured as Dictionary
    }

    private fun mockSnapshot(
        key: String?,
        value: Any?,
        exists: Boolean = value != null,
    ): DataSnapshot =
        mockk<DataSnapshot>().also {
            every { it.key } returns key
            every { it.value } returns value
            every { it.exists() } returns exists
        }

    @Nested
    @DisplayName("databaseSignals()")
    inner class DatabaseSignals {
        @Test
        fun `registers ten uniquely prefixed dictionary signals`() {
            val signals = databaseUnderTest.databaseSignals()
            assertEquals(10, signals.size)
            assertTrue(signals.all { it.name.startsWith("database_") })
            assertEquals(
                setOf(
                    "database_value_written",
                    "database_write_failed",
                    "database_children_updated",
                    "database_update_failed",
                    "database_value_removed",
                    "database_remove_failed",
                    "database_value_query_completed",
                    "database_value_query_failed",
                    "database_value_changed",
                    "database_tracking_failed",
                ),
                signals.map { it.name }.toSet(),
            )
        }
    }

    @Nested
    @DisplayName("setValue()")
    inner class SetValue {
        @Test
        fun `writes the converted value at the normalized path`() {
            every { mockRef.setValue(any()) } returns Fixtures.successTask<Void?>(null)

            databaseUnderTest.setValue(request("/players/alice/", 42))

            verify { mockDatabase.getReference("players/alice") }
            verify { mockRef.setValue(42L) }
        }

        @Test
        fun `emits database_value_written with path, key and value on success`() {
            every { mockRef.setValue(any()) } returns Fixtures.successTask<Void?>(null)

            databaseUnderTest.setValue(request("players/alice", "ready"))

            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_WRITTEN)
            assertEquals("players/alice", data["path"])
            assertEquals("alice", data["key"])
            assertEquals("ready", data["value"])
            assertEquals(true, data["exists"])
        }

        @Test
        fun `uses the root reference for an empty path`() {
            every { mockRef.setValue(any()) } returns Fixtures.successTask<Void?>(null)

            databaseUnderTest.setValue(request("/", "x"))

            verify { mockDatabase.reference }
            verify(exactly = 0) { mockDatabase.getReference(any<String>()) }
        }

        @Test
        fun `emits database_write_failed on failure`() {
            every { mockRef.setValue(any()) } returns Fixtures.failureTask<Void?>(RuntimeException("Permission denied"))

            databaseUnderTest.setValue(request("players/alice", 1))

            val data = emitted(RealtimeDatabase.SIGNAL_WRITE_FAILED)
            assertEquals("players/alice", data["path"])
            assertEquals("Permission denied", data["error"])
            verify(exactly = 0) { mockPlugin.emitGodotSignal(RealtimeDatabase.SIGNAL_VALUE_WRITTEN, any()) }
        }

        @Test
        fun `emits database_write_failed when the path is invalid`() {
            every { mockDatabase.getReference("bad.path") } throws DatabaseException("Invalid Firebase Database path")

            databaseUnderTest.setValue(request("bad.path", 1))

            assertEquals("Invalid Firebase Database path", emitted(RealtimeDatabase.SIGNAL_WRITE_FAILED)["error"])
        }
    }

    @Nested
    @DisplayName("pushValue()")
    inner class PushValue {
        @Test
        fun `writes under a generated key and reports it`() {
            val childRef = mockk<DatabaseReference>(relaxed = true)
            every { childRef.key } returns "-Nxyz"
            every { mockRef.push() } returns childRef
            every { childRef.setValue(any()) } returns Fixtures.successTask<Void?>(null)

            databaseUnderTest.pushValue(request("messages", "hello"))

            verify { childRef.setValue("hello") }
            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_WRITTEN)
            assertEquals("messages/-Nxyz", data["path"])
            assertEquals("-Nxyz", data["key"])
        }

        @Test
        fun `emits database_write_failed with the child path on failure`() {
            val childRef = mockk<DatabaseReference>(relaxed = true)
            every { childRef.key } returns "-Nxyz"
            every { mockRef.push() } returns childRef
            every { childRef.setValue(any()) } returns Fixtures.failureTask<Void?>(RuntimeException("Offline"))

            databaseUnderTest.pushValue(request("messages", "hello"))

            assertEquals("messages/-Nxyz", emitted(RealtimeDatabase.SIGNAL_WRITE_FAILED)["path"])
        }
    }

    @Nested
    @DisplayName("updateChildren()")
    inner class UpdateChildren {
        @Test
        fun `updates the given children and emits database_children_updated`() {
            val updates = slot<Map<String, Any?>>()
            every { mockRef.updateChildren(capture(updates)) } returns Fixtures.successTask<Void?>(null)
            val values = Dictionary().apply { this["score"] = 10L }

            databaseUnderTest.updateChildren(request("players/alice", values))

            assertEquals(mapOf("score" to 10L), updates.captured)
            assertEquals(values, emitted(RealtimeDatabase.SIGNAL_CHILDREN_UPDATED)["value"])
        }

        @Test
        fun `emits database_update_failed when values is not a dictionary`() {
            databaseUnderTest.updateChildren(request("players/alice", 5))

            verify(exactly = 0) { mockRef.updateChildren(any()) }
            assertEquals("players/alice", emitted(RealtimeDatabase.SIGNAL_UPDATE_FAILED)["path"])
        }

        @Test
        fun `emits database_update_failed on failure`() {
            every { mockRef.updateChildren(any()) } returns Fixtures.failureTask<Void?>(RuntimeException("Denied"))

            databaseUnderTest.updateChildren(request("players/alice", Dictionary()))

            assertEquals("Denied", emitted(RealtimeDatabase.SIGNAL_UPDATE_FAILED)["error"])
        }
    }

    @Nested
    @DisplayName("getValue()")
    inner class GetValue {
        @Test
        fun `emits database_value_query_completed with the converted value`() {
            val snapshot = mockSnapshot("alice", mapOf("score" to 3L, "tags" to listOf("a", "b")))
            every { mockRef.get() } returns Fixtures.successTask(snapshot)

            databaseUnderTest.getValue("players/alice")

            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_QUERY_COMPLETED)
            assertEquals(true, data["exists"])
            val value = data["value"] as Dictionary
            assertEquals(3L, value["score"])
            assertArrayEquals(arrayOf<Any?>("a", "b"), value["tags"] as Array<*>)
        }

        @Test
        fun `reports a missing location as not existing`() {
            every { mockRef.get() } returns Fixtures.successTask(mockSnapshot("ghost", null))

            databaseUnderTest.getValue("players/ghost")

            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_QUERY_COMPLETED)
            assertEquals(false, data["exists"])
            assertNull(data["value"])
        }

        @Test
        fun `emits database_value_query_failed on failure`() {
            every { mockRef.get() } returns Fixtures.failureTask<DataSnapshot>(RuntimeException("Client is offline"))

            databaseUnderTest.getValue("players/alice")

            assertEquals("Client is offline", emitted(RealtimeDatabase.SIGNAL_VALUE_QUERY_FAILED)["error"])
        }
    }

    @Nested
    @DisplayName("removeValue()")
    inner class RemoveValue {
        @Test
        fun `emits database_value_removed on success`() {
            every { mockRef.removeValue() } returns Fixtures.successTask<Void?>(null)

            databaseUnderTest.removeValue("players/alice")

            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_REMOVED)
            assertEquals("players/alice", data["path"])
            assertEquals(false, data["exists"])
        }

        @Test
        fun `emits database_remove_failed on failure`() {
            every { mockRef.removeValue() } returns Fixtures.failureTask<Void?>(RuntimeException("Denied"))

            databaseUnderTest.removeValue("players/alice")

            assertEquals("Denied", emitted(RealtimeDatabase.SIGNAL_REMOVE_FAILED)["error"])
        }
    }

    @Nested
    @DisplayName("trackValue() / stopTrackingValue()")
    inner class Tracking {
        private val listener = slot<ValueEventListener>()

        @BeforeEach
        fun captureListener() {
            every { mockRef.addValueEventListener(capture(listener)) } answers { listener.captured }
        }

        @Test
        fun `emits database_value_changed on data change`() {
            databaseUnderTest.trackValue("players/alice")
            listener.captured.onDataChange(mockSnapshot("alice", 7L))

            val data = emitted(RealtimeDatabase.SIGNAL_VALUE_CHANGED)
            assertEquals(7L, data["value"])
            assertEquals("players/alice", data["path"])
        }

        @Test
        fun `tracking the same path twice attaches one listener`() {
            databaseUnderTest.trackValue("players/alice")
            databaseUnderTest.trackValue("/players/alice")

            verify(exactly = 1) { mockRef.addValueEventListener(any()) }
        }

        @Test
        fun `stopTrackingValue detaches the listener`() {
            databaseUnderTest.trackValue("players/alice")
            databaseUnderTest.stopTrackingValue("players/alice")

            verify { mockRef.removeEventListener(listener.captured) }
        }

        @Test
        fun `stopTrackingValue on an untracked path does nothing`() {
            databaseUnderTest.stopTrackingValue("players/alice")

            verify(exactly = 0) { mockRef.removeEventListener(any<ValueEventListener>()) }
        }

        @Test
        fun `cancellation emits database_tracking_failed and allows tracking again`() {
            val error = mockk<DatabaseError>()
            every { error.message } returns "Permission denied"

            databaseUnderTest.trackValue("players/alice")
            listener.captured.onCancelled(error)
            databaseUnderTest.trackValue("players/alice")

            assertEquals("Permission denied", emitted(RealtimeDatabase.SIGNAL_TRACKING_FAILED)["error"])
            verify(exactly = 2) { mockRef.addValueEventListener(any()) }
        }
    }

    @Nested
    @DisplayName("value conversion")
    inner class ValueConversion {
        @Test
        fun `toDatabaseValue widens numbers and converts arrays to lists`() {
            assertEquals(5L, RealtimeDatabase.toDatabaseValue(5))
            assertEquals(1.5, RealtimeDatabase.toDatabaseValue(1.5f))
            assertEquals(listOf(1L, "a"), RealtimeDatabase.toDatabaseValue(arrayOf<Any?>(1, "a")))
            assertEquals(listOf(1L, 2L), RealtimeDatabase.toDatabaseValue(intArrayOf(1, 2)))
            assertNull(RealtimeDatabase.toDatabaseValue(null))
        }

        @Test
        fun `toDatabaseValue converts nested dictionaries to string-keyed maps`() {
            val nested = Dictionary().apply { this["inner"] = arrayOf<Any?>(true) }
            val value = Dictionary().apply { this["outer"] = nested }

            assertEquals(mapOf("outer" to mapOf("inner" to listOf(true))), RealtimeDatabase.toDatabaseValue(value))
        }

        @Test
        fun `toGodotValue converts maps to dictionaries and lists to arrays`() {
            val converted = RealtimeDatabase.toGodotValue(mapOf("list" to listOf(1L, mapOf("x" to 2.0))))

            assertTrue(converted is Dictionary)
            val list = (converted as Dictionary)["list"] as Array<*>
            assertEquals(1L, list[0])
            assertTrue(list[1] is Dictionary)
            assertEquals(2.0, (list[1] as Dictionary)["x"])
        }

        @Test
        fun `normalizePath strips surrounding slashes`() {
            assertEquals("a/b", RealtimeDatabase.normalizePath("/a/b/"))
            assertEquals("", RealtimeDatabase.normalizePath("/"))
            assertFalse(RealtimeDatabase.normalizePath("a").startsWith("/"))
        }
    }
}
