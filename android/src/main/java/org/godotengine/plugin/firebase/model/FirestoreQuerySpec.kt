//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//
package org.godotengine.plugin.firebase.model

import com.google.firebase.firestore.FieldPath
import com.google.firebase.firestore.Query
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * A query parsed from the JSON spec that `run_query` / `run_count` receive:
 *
 *     {"where": [[field, op, value], ...], "order_by": [[field, "asc" | "desc"], ...], "limit": n}
 *
 * Every key is optional. `op` is one of `==`, `<`, `<=`, `>`, `>=` or `in`; a dotted field
 * names a nested field and [DOCUMENT_ID_FIELD] names the document id. [parse] rejects every
 * spec the Firestore SDKs would throw on when the query is built (the iOS SDK raises an
 * Objective-C exception that Swift cannot catch), so a bad spec always fails as a signal.
 * The iOS `FirestoreQuerySpec` applies the same rules.
 */
class FirestoreQuerySpec private constructor(
    val filters: List<Filter>,
    val orders: List<Order>,
    val limit: Long?,
) {
    data class Filter(
        val field: String,
        val op: String,
        val value: Any?,
    )

    data class Order(
        val field: String,
        val descending: Boolean,
    )

    fun applyTo(base: Query): Query {
        var query = base
        for (filter in filters) {
            query = query.where(filter)
        }
        for (order in orders) {
            val direction = if (order.descending) Query.Direction.DESCENDING else Query.Direction.ASCENDING
            query = query.orderBy(fieldPath(order.field), direction)
        }
        return if (limit != null) query.limit(limit) else query
    }

    private fun Query.where(filter: Filter): Query {
        val path = fieldPath(filter.field)
        val value = filter.value
        if (filter.op == OP_EQUAL) return whereEqualTo(path, value)
        if (filter.op == OP_IN) return whereIn(path, (value as List<*>).filterNotNull())
        val bound = checkNotNull(value)
        return when (filter.op) {
            "<" -> whereLessThan(path, bound)
            "<=" -> whereLessThanOrEqualTo(path, bound)
            ">" -> whereGreaterThan(path, bound)
            else -> whereGreaterThanOrEqualTo(path, bound)
        }
    }

    companion object {
        const val DOCUMENT_ID_FIELD = "__name__"

        // Firestore's own cap on the values of one `in` filter.
        const val MAX_IN_VALUES = 30

        // The iOS SDK stores the limit as a 32-bit integer.
        const val MAX_LIMIT = Int.MAX_VALUE.toLong()

        private const val OP_EQUAL = "=="
        private const val OP_IN = "in"
        private val OPERATORS = setOf(OP_EQUAL, "<", "<=", ">", ">=", OP_IN)
        private val KEYS = setOf("where", "order_by", "limit")

        /** Parses [json]; throws [IllegalArgumentException] naming the first problem. */
        fun parse(json: String): FirestoreQuerySpec {
            val root =
                try {
                    JSONObject(json)
                } catch (e: JSONException) {
                    throw IllegalArgumentException("Invalid query: not a JSON object", e)
                }
            val unknown = root.keys().asSequence().firstOrNull { it !in KEYS }
            require(unknown == null) { "Invalid query: unknown key '$unknown'" }
            return FirestoreQuerySpec(
                parseFilters(optionalArray(root, "where")),
                parseOrders(optionalArray(root, "order_by")),
                parseLimit(root),
            )
        }

        private fun fieldPath(field: String): FieldPath =
            if (field == DOCUMENT_ID_FIELD) {
                FieldPath.documentId()
            } else {
                FieldPath.of(*field.split(".").toTypedArray())
            }

        private fun optionalArray(
            root: JSONObject,
            key: String,
        ): JSONArray {
            if (!root.has(key)) return JSONArray()
            return root.get(key) as? JSONArray ?: throw IllegalArgumentException("Invalid query: '$key' is not a list")
        }

        private fun parseFilters(where: JSONArray): List<Filter> =
            (0 until where.length()).map { index ->
                val clause = tuple(where.get(index), 3, "where")
                val field = parseField(clause.get(0))
                val op = clause.get(1) as? String ?: ""
                require(op in OPERATORS) { "Invalid query: unsupported operator '${clause.get(1)}'" }
                val raw = clause.get(2)
                val value = if (op == OP_IN) parseInValues(field, raw) else parseValue(field, op, raw)
                Filter(field, op, value)
            }

        private fun parseOrders(orderBy: JSONArray): List<Order> =
            (0 until orderBy.length()).map { index ->
                val clause = tuple(orderBy.get(index), 2, "order_by")
                val direction = clause.get(1)
                require(direction == "asc" || direction == "desc") {
                    "Invalid query: order direction must be 'asc' or 'desc'"
                }
                Order(parseField(clause.get(0)), direction == "desc")
            }

        private fun parseLimit(root: JSONObject): Long? {
            if (!root.has("limit")) return null
            val limit = root.get("limit")
            require((limit is Int || limit is Long) && (limit as Number).toLong() in 1..MAX_LIMIT) {
                "Invalid query: limit must be an integer from 1 to $MAX_LIMIT"
            }
            return (limit as Number).toLong()
        }

        private fun tuple(
            raw: Any,
            size: Int,
            key: String,
        ): JSONArray {
            require(raw is JSONArray && raw.length() == size) {
                "Invalid query: each '$key' entry must be a list of $size items"
            }
            return raw
        }

        private fun parseField(raw: Any): String {
            require(raw is String && raw.isNotEmpty()) { "Invalid query: a field must be a non-empty string" }
            require(raw == DOCUMENT_ID_FIELD || raw.split(".").none { it.isEmpty() }) {
                "Invalid query: invalid field path '$raw'"
            }
            return raw
        }

        private fun parseInValues(
            field: String,
            raw: Any,
        ): List<Any> {
            require(raw is JSONArray && raw.length() in 1..MAX_IN_VALUES) {
                "Invalid query: 'in' needs a list of 1 to $MAX_IN_VALUES values"
            }
            // parseValue rejects null for every operator but '=='.
            return (0 until raw.length()).mapNotNull { index -> parseValue(field, OP_IN, raw.get(index)) }
        }

        private fun parseValue(
            field: String,
            op: String,
            raw: Any,
        ): Any? {
            val value = scalar(raw)
            if (field == DOCUMENT_ID_FIELD) {
                require(value is String && value.isNotEmpty() && !value.contains('/')) {
                    "Invalid query: a document id must be a non-empty string without '/'"
                }
            }
            require(value != null || op == OP_EQUAL) { "Invalid query: only '==' can compare with null" }
            return value
        }

        // org.json yields Integer/Long for whole numbers and Double or BigDecimal (depending on
        // the implementation) for decimals; Firestore accepts only Long and Double.
        private fun scalar(raw: Any): Any? =
            when (raw) {
                JSONObject.NULL -> null
                is String, is Boolean -> raw
                is Int, is Long -> (raw as Number).toLong()
                is Number -> raw.toDouble()
                else -> throw IllegalArgumentException("Invalid query: values must be strings, numbers or booleans")
            }
    }
}
