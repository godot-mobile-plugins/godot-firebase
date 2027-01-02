//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase

import com.google.firebase.firestore.FieldPath
import com.google.firebase.firestore.Query
import io.mockk.every
import io.mockk.mockk
import io.mockk.verifyOrder
import org.godotengine.plugin.firebase.model.FirestoreQuerySpec
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test
import org.junit.jupiter.params.ParameterizedTest
import org.junit.jupiter.params.provider.ValueSource

/**
 * Unit-tests for [FirestoreQuerySpec]: the JSON spec parser and how a parsed spec builds a
 * Firestore [Query]. Every spec the SDK would reject must fail in [FirestoreQuerySpec.parse].
 */
@DisplayName("FirestoreQuerySpec")
class FirestoreQuerySpecTest {
    @Nested
    @DisplayName("parse()")
    inner class Parse {
        @Test
        @DisplayName("an empty spec has no filters, orders or limit")
        fun `empty spec`() {
            val spec = FirestoreQuerySpec.parse("{}")

            assertTrue(spec.filters.isEmpty())
            assertTrue(spec.orders.isEmpty())
            assertNull(spec.limit)
        }

        @Test
        @DisplayName("reads filters, orders and the limit in order")
        fun `reads every clause`() {
            val spec =
                FirestoreQuerySpec.parse(
                    """{"where": [["country", "==", "RO"], ["stars", ">", 120]],
                        "order_by": [["stars", "desc"], ["__name__", "asc"]], "limit": 100}""",
                )

            assertEquals(
                listOf(
                    FirestoreQuerySpec.Filter("country", "==", "RO"),
                    FirestoreQuerySpec.Filter("stars", ">", 120L),
                ),
                spec.filters,
            )
            assertEquals(
                listOf(FirestoreQuerySpec.Order("stars", true), FirestoreQuerySpec.Order("__name__", false)),
                spec.orders,
            )
            assertEquals(100L, spec.limit)
        }

        @Test
        @DisplayName("hands Firestore only Long and Double numbers")
        fun `normalizes numbers`() {
            val spec = FirestoreQuerySpec.parse("""{"where": [["a", "==", 7], ["b", "<", 2.5], ["c", "in", [1, 2]]]}""")

            assertEquals(7L, spec.filters[0].value)
            assertEquals(2.5, spec.filters[1].value)
            assertEquals(listOf(1L, 2L), spec.filters[2].value)
        }

        @Test
        @DisplayName("keeps null for an equality filter")
        fun `equality with null`() {
            val spec = FirestoreQuerySpec.parse("""{"where": [["a", "==", null]]}""")

            assertNull(spec.filters[0].value)
        }

        @ParameterizedTest
        @DisplayName("rejects a spec the SDK would throw on")
        @ValueSource(
            strings = [
                "[]",
                "not json",
                """{"filter": []}""",
                """{"where": {}}""",
                """{"where": [["a", "=="]]}""",
                """{"where": [["a", "!=", 1]]}""",
                """{"where": [["", "==", 1]]}""",
                """{"where": [["a..b", "==", 1]]}""",
                """{"where": [["a", "<", null]]}""",
                """{"where": [["a", "==", [1]]]}""",
                """{"where": [["a", "in", []]]}""",
                """{"where": [["a", "in", 1]]}""",
                """{"where": [["a", "in", [1, null]]]}""",
                """{"where": [["__name__", "==", ""]]}""",
                """{"where": [["__name__", "<", "a/b"]]}""",
                """{"where": [["__name__", "in", ["a", 2]]]}""",
                """{"order_by": [["a", "up"]]}""",
                """{"order_by": [["a"]]}""",
                """{"limit": 0}""",
                """{"limit": 2.5}""",
                """{"limit": true}""",
                """{"limit": "5"}""",
                """{"limit": 2147483648}""",
            ],
        )
        fun `rejects invalid specs`(json: String) {
            assertThrows(IllegalArgumentException::class.java) { FirestoreQuerySpec.parse(json) }
        }

        @Test
        @DisplayName("accepts the most values an in filter allows, and no more")
        fun `caps in values`() {
            val allowed = (1..FirestoreQuerySpec.MAX_IN_VALUES).joinToString(",")

            FirestoreQuerySpec.parse("""{"where": [["a", "in", [$allowed]]]}""")
            assertThrows(IllegalArgumentException::class.java) {
                FirestoreQuerySpec.parse("""{"where": [["a", "in", [$allowed, 0]]]}""")
            }
        }
    }

    @Nested
    @DisplayName("applyTo()")
    inner class ApplyTo {
        @Test
        @DisplayName("returns the base query for an empty spec")
        fun `empty spec keeps the base`() {
            val base = mockk<Query>()

            assertSame(base, FirestoreQuerySpec.parse("{}").applyTo(base))
        }

        @Test
        @DisplayName("adds filters, then orders, then the limit")
        fun `builds the query in order`() {
            val query = mockk<Query>()
            every { query.whereEqualTo(any<FieldPath>(), any()) } returns query
            every { query.whereGreaterThan(any<FieldPath>(), any()) } returns query
            every { query.whereLessThan(any<FieldPath>(), any()) } returns query
            every { query.whereIn(any<FieldPath>(), any()) } returns query
            every { query.orderBy(any<FieldPath>(), any()) } returns query
            every { query.limit(any()) } returns query
            val spec =
                FirestoreQuerySpec.parse(
                    """{"where": [["meta.country", "==", "RO"], ["stars", ">", 120],
                        ["__name__", "<", "uid-7"], ["__name__", "in", ["a", "b"]]],
                        "order_by": [["stars", "desc"], ["__name__", "asc"]], "limit": 3}""",
                )

            spec.applyTo(query)

            verifyOrder {
                query.whereEqualTo(FieldPath.of("meta", "country"), "RO")
                query.whereGreaterThan(FieldPath.of("stars"), 120L)
                query.whereLessThan(FieldPath.documentId(), "uid-7")
                query.whereIn(FieldPath.documentId(), listOf("a", "b"))
                query.orderBy(FieldPath.of("stars"), Query.Direction.DESCENDING)
                query.orderBy(FieldPath.documentId(), Query.Direction.ASCENDING)
                query.limit(3L)
            }
        }
    }
}
