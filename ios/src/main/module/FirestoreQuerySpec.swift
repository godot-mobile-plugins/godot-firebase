//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

// Pure Foundation, like Firestore.swift: the test target compiles this file
// without linking the Firebase SDK.

import Foundation

// MARK: - FirestoreQuerySpec

/// A query parsed from the JSON spec that `runQuery` / `runCount` receive:
///
///     {"where": [[field, op, value], ...], "order_by": [[field, "asc" | "desc"], ...], "limit": n}
///
/// Every key is optional. `op` is one of `==`, `<`, `<=`, `>`, `>=` or `in`; a
/// dotted field names a nested field and `documentIdField` names the document
/// id. `parse` rejects every spec the Firestore SDK would raise an
/// Objective-C exception on when the query is built, because Swift cannot
/// catch those, so a bad spec always fails as a signal instead of crashing.
/// The Android `FirestoreQuerySpec` applies the same rules.
public struct FirestoreQuerySpec {

	/// One `where` clause. `value` is `NSNull` for a null comparison and an
	/// array of scalars for `in`; scalars are `String`, `Bool`, `Int64` or `Double`.
	struct Filter {
		let field: String
		let op: String
		let value: Any
	}

	struct Order {
		let field: String
		let descending: Bool
	}

	/// The first problem `parse` found, worded like the Android parser's.
	struct InvalidQuery: LocalizedError {
		let message: String
		var errorDescription: String? { message }
	}

	static let documentIdField = "__name__"

	/// Firestore's own cap on the values of one `in` filter.
	static let maxInValues = 30

	/// The SDKs store the limit as a 32-bit integer.
	static let maxLimit = Int64(Int32.max)

	static let equal = "=="
	static let isIn = "in"
	private static let operators: Set<String> = [equal, "<", "<=", ">", ">=", isIn]
	private static let keys: Set<String> = ["where", "order_by", "limit"]

	let filters: [Filter]
	let orders: [Order]
	let limit: Int?

	/// Parses `json`; throws `InvalidQuery` naming the first problem.
	static func parse(_ json: String) throws -> FirestoreQuerySpec {
		guard let data = json.data(using: .utf8),
			let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
			throw InvalidQuery(message: "Invalid query: not a JSON object")
		}
		if let unknown = root.keys.sorted().first(where: { !keys.contains($0) }) {
			throw InvalidQuery(message: "Invalid query: unknown key '\(unknown)'")
		}
		return try FirestoreQuerySpec(
			filters: optionalArray(root, "where").map(parseFilter),
			orders: optionalArray(root, "order_by").map(parseOrder),
			limit: parseLimit(root["limit"])
		)
	}

	/// Whether the SDK accepts `path` as a collection path: the same rules it
	/// enforces with an exception (non-empty, no `//`, an odd number of segments).
	static func isValidCollectionPath(_ path: String) -> Bool {
		guard !path.isEmpty, !path.contains("//") else { return false }
		return path.split(separator: "/").count % 2 == 1
	}

	// MARK: - Private

	private static func optionalArray(_ root: [String: Any], _ key: String) throws -> [Any] {
		guard let raw = root[key] else { return [] }
		guard let items = raw as? [Any] else {
			throw InvalidQuery(message: "Invalid query: '\(key)' is not a list")
		}
		return items
	}

	private static func parseFilter(_ raw: Any) throws -> Filter {
		let clause = try tuple(raw, size: 3, key: "where")
		let field = try parseField(clause[0])
		guard let op = clause[1] as? String, operators.contains(op) else {
			throw InvalidQuery(message: "Invalid query: unsupported operator '\(clause[1])'")
		}
		let value: Any = try op == isIn ? parseInValues(field, clause[2]) : parseValue(field, op, clause[2])
		return Filter(field: field, op: op, value: value)
	}

	private static func parseOrder(_ raw: Any) throws -> Order {
		let clause = try tuple(raw, size: 2, key: "order_by")
		let direction = clause[1] as? String
		guard direction == "asc" || direction == "desc" else {
			throw InvalidQuery(message: "Invalid query: order direction must be 'asc' or 'desc'")
		}
		let field = try parseField(clause[0])
		return Order(field: field, descending: direction == "desc")
	}

	private static func parseLimit(_ raw: Any?) throws -> Int? {
		guard let raw else { return nil }
		guard let number = raw as? NSNumber, !isBoolean(number), !isFloatingPoint(number),
			(1...maxLimit).contains(number.int64Value) else {
			throw InvalidQuery(message: "Invalid query: limit must be an integer from 1 to \(maxLimit)")
		}
		return number.intValue
	}

	private static func tuple(_ raw: Any, size: Int, key: String) throws -> [Any] {
		guard let items = raw as? [Any], items.count == size else {
			throw InvalidQuery(message: "Invalid query: each '\(key)' entry must be a list of \(size) items")
		}
		return items
	}

	private static func parseField(_ raw: Any) throws -> String {
		guard let field = raw as? String, !field.isEmpty else {
			throw InvalidQuery(message: "Invalid query: a field must be a non-empty string")
		}
		let segments = field.split(separator: ".", omittingEmptySubsequences: false)
		guard field == documentIdField || !segments.contains(where: { $0.isEmpty }) else {
			throw InvalidQuery(message: "Invalid query: invalid field path '\(field)'")
		}
		return field
	}

	private static func parseInValues(_ field: String, _ raw: Any) throws -> [Any] {
		guard let items = raw as? [Any], (1...maxInValues).contains(items.count) else {
			throw InvalidQuery(message: "Invalid query: 'in' needs a list of 1 to \(maxInValues) values")
		}
		return try items.map { try parseValue(field, isIn, $0) }
	}

	private static func parseValue(_ field: String, _ op: String, _ raw: Any) throws -> Any {
		let value = try scalar(raw)
		if field == documentIdField {
			guard let documentId = value as? String, !documentId.isEmpty, !documentId.contains("/") else {
				throw InvalidQuery(message: "Invalid query: a document id must be a non-empty string without '/'")
			}
		}
		guard !(value is NSNull) || op == equal else {
			throw InvalidQuery(message: "Invalid query: only '==' can compare with null")
		}
		return value
	}

	// JSONSerialization yields NSNumber for every number and boolean; Firestore
	// needs the boolean, integer and double cases told apart.
	private static func scalar(_ raw: Any) throws -> Any {
		if raw is NSNull || raw is String {
			return raw
		}
		guard let number = raw as? NSNumber else {
			throw InvalidQuery(message: "Invalid query: values must be strings, numbers or booleans")
		}
		if isBoolean(number) {
			return number.boolValue
		}
		return isFloatingPoint(number) ? exactDouble(number) as Any : number.int64Value as Any
	}

	// JSONSerialization returns some decimals as NSDecimalNumber, whose doubleValue can be slightly
	// off. Its text keeps every digit, while the text of an ordinary NSNumber can be rounded.
	private static func exactDouble(_ number: NSNumber) -> Double {
		(number as? NSDecimalNumber).flatMap { Double($0.stringValue) } ?? number.doubleValue
	}

	private static func isBoolean(_ number: NSNumber) -> Bool {
		CFGetTypeID(number) == CFBooleanGetTypeID()
	}

	private static func isFloatingPoint(_ number: NSNumber) -> Bool {
		let type = String(cString: number.objCType)
		return type == "d" || type == "f"
	}
}
