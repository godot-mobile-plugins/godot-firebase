//
// © 2026-present Firebase Team https://github.com/firebase-team
//

@testable import firebase_plugin
import XCTest

// MARK: - getCollection

extension FirestoreTests {

	// -----------------------------------------------------------------------
	// MARK: getCollection — success
	// -----------------------------------------------------------------------

	func test_getCollection_callsBackendOnce() {
		backend.collectionData = ["doc-1": ["name": "Alice"]]

		sut.getCollection(FirestoreFixtures.defaultCollection)

		XCTAssertEqual(backend.getCollectionCallCount, 1)
	}

	func test_getCollection_emitsCollectionQueryCompleted_onSuccess() {
		backend.collectionData = ["doc-1": ["name": "Alice"]]

		sut.getCollection(FirestoreFixtures.defaultCollection)

		XCTAssertEqual(emitter.collectionQueryResults.count, 1)
		XCTAssertTrue(emitter.collectionQueryFailures.isEmpty)
	}

	func test_getCollection_emittedResult_hasCorrectCollection() {
		backend.collectionData = ["doc-1": ["name": "Alice"]]

		sut.getCollection("orders")

		XCTAssertEqual(emitter.lastCollectionQueryResult?.collection, "orders")
	}

	func test_getCollection_emittedResult_keepsNonAsciiCollection() {
		backend.collectionData = ["doc-1": ["name": "Alice"]]

		sut.getCollection("équipes")

		XCTAssertEqual(emitter.lastCollectionQueryResult?.collection, "équipes")
	}

	func test_getCollection_emittedResult_containsAllDocumentIds() {
		backend.collectionData = [
			"doc-1": ["name": "Alice"],
			"doc-2": ["name": "Bob"],
			"doc-3": ["name": "Carol"]
		]

		sut.getCollection(FirestoreFixtures.defaultCollection)

		let result = emitter.lastCollectionQueryResult
		for (documentId, name) in ["doc-1": "Alice", "doc-2": "Bob", "doc-3": "Carol"] {
			let fields = result?.document(withId: documentId)?.documentDataAsDictionary()
			XCTAssertEqual(fields?["name"] as? String, name)
		}
	}

	func test_getCollection_emittedDocuments_haveDocumentShape() {
		backend.collectionData = ["doc-1": ["name": "Alice"]]

		sut.getCollection("orders")

		let document = emitter.lastCollectionQueryResult?.document(withId: "doc-1")
		XCTAssertEqual(document?.collection, "orders")
		XCTAssertEqual(document?.documentId, "doc-1")
		XCTAssertEqual(document?.documentDataAsDictionary()["name"] as? String, "Alice")
	}

	func test_getCollection_nonAsciiDocumentId_findsDocumentFields() {
		backend.collectionData = ["zoë": ["name": "Zoë"]]

		sut.getCollection("équipes")

		let document = emitter.lastCollectionQueryResult?.document(withId: "zoë")
		XCTAssertEqual(document?.collection, "équipes")
		XCTAssertEqual(document?.documentId, "zoë")
		XCTAssertEqual(document?.documentDataAsDictionary()["name"] as? String, "Zoë")
	}

	func test_getCollection_emptyCollection_emitsSuccessWithNoDocuments() {
		backend.collectionData = [:]

		sut.getCollection(FirestoreFixtures.defaultCollection)

		XCTAssertEqual(emitter.collectionQueryResults.count, 1)
		XCTAssertTrue(emitter.collectionQueryFailures.isEmpty)
	}

	// -----------------------------------------------------------------------
	// MARK: getCollection — failure
	// -----------------------------------------------------------------------

	func test_getCollection_emitsCollectionQueryFailed_onError() {
		backend.getCollectionError = FirestoreFixtures.makeError("Offline")

		sut.getCollection(FirestoreFixtures.defaultCollection)

		XCTAssertEqual(emitter.collectionQueryFailures.count, 1)
		XCTAssertTrue(emitter.collectionQueryResults.isEmpty)
	}

	func test_getCollection_queryFailure_containsCollection() {
		backend.getCollectionError = FirestoreFixtures.makeError()

		sut.getCollection("orders")

		XCTAssertEqual(emitter.lastCollectionQueryFailure?.collection, "orders")
	}

	func test_getCollection_queryFailure_containsErrorMessage() {
		backend.getCollectionError = FirestoreFixtures.makeError("Offline")

		sut.getCollection(FirestoreFixtures.defaultCollection)

		XCTAssertEqual(emitter.lastCollectionQueryFailure?.error, "Offline")
	}
}

// MARK: - runQuery

extension FirestoreTests {

	func test_runQuery_emitsDocumentIdsInQueryOrder() {
		backend.queryRows = [(id: "b", data: ["stars": 9]), (id: "a", data: ["stars": 3])]

		sut.runQuery("r1", collection: "profiles", queryJson: "{}")

		XCTAssertEqual(emitter.queryResults.count, 1)
		XCTAssertEqual(emitter.queryResults.first?.requestId, "r1")
		XCTAssertEqual(emitter.queryResults.first?.result.collection, "profiles")
		XCTAssertEqual(emitter.queryResults.first?.result.documentIds(), ["b", "a"])
		XCTAssertTrue(emitter.queryFailures.isEmpty)
	}

	func test_runQuery_emitsDocumentsInAndroidShape() {
		backend.queryRows = [(id: "a", data: ["stars": 3])]

		sut.runQuery("r1", collection: "profiles", queryJson: "{}")

		let document = emitter.queryResults.first?.result.document(withId: "a")
		XCTAssertEqual(document?.collection, "profiles")
		XCTAssertEqual(document?.documentId, "a")
		XCTAssertEqual(document?.documentDataAsDictionary()["stars"] as? Int, 3)
	}

	func test_runQuery_passesParsedSpecToBackend() {
		sut.runQuery("r1", collection: "profiles",
			queryJson: #"{"where": [["stars", ">", 5]], "order_by": [["stars", "desc"]], "limit": 100}"#)

		let spec = backend.lastQuerySpec
		XCTAssertEqual(backend.runQueryCallCount, 1)
		XCTAssertEqual(spec?.filters.first?.field, "stars")
		XCTAssertEqual(spec?.filters.first?.op, ">")
		XCTAssertEqual(spec?.filters.first?.value as? Int64, 5)
		XCTAssertEqual(spec?.orders.first?.field, "stars")
		XCTAssertEqual(spec?.orders.first?.descending, true)
		XCTAssertEqual(spec?.limit, 100)
	}

	func test_runQuery_nonAsciiIds_roundTrip() {
		backend.queryRows = [(id: "Ștefan-ü", data: [:])]

		sut.runQuery("r1", collection: "profiles", queryJson: "{}")

		XCTAssertEqual(emitter.queryResults.first?.result.documentIds(), ["Ștefan-ü"])
	}

	// Firestore tells "é" as one character from "e" with an accent after it; Swift calls them equal.
	func test_runQuery_idsThatSwiftCallsEqual_keepTheirOwnDocuments() {
		backend.queryRows = [(id: "caf\u{e9}", data: ["stars": 9]), (id: "cafe\u{301}", data: ["stars": 3])]

		sut.runQuery("r1", collection: "profiles", queryJson: "{}")

		let result = emitter.queryResults.first?.result
		XCTAssertEqual(result?.document(withId: "caf\u{e9}")?.documentDataAsDictionary()["stars"] as? Int, 9)
		XCTAssertEqual(result?.document(withId: "cafe\u{301}")?.documentDataAsDictionary()["stars"] as? Int, 3)
	}

	func test_runQuery_backendError_emitsQueryFailedWithRequestId() {
		backend.runQueryError = FirestoreFixtures.makeError("Offline")

		sut.runQuery("r2", collection: "profiles", queryJson: "{}")

		XCTAssertEqual(emitter.queryFailures.count, 1)
		XCTAssertEqual(emitter.queryFailures.first?.requestId, "r2")
		XCTAssertEqual(emitter.queryFailures.first?.error.collection, "profiles")
		XCTAssertEqual(emitter.queryFailures.first?.error.error, "Offline")
		XCTAssertTrue(emitter.queryResults.isEmpty)
	}

	func test_runQuery_invalidSpec_failsWithoutCallingBackend() {
		sut.runQuery("r3", collection: "profiles", queryJson: #"{"limit": 0}"#)

		XCTAssertEqual(backend.runQueryCallCount, 0)
		XCTAssertEqual(emitter.queryFailures.first?.requestId, "r3")
		XCTAssertTrue(emitter.queryFailures.first?.error.error.hasPrefix("Invalid query:") ?? false)
	}

	func test_runQuery_invalidCollectionPath_failsWithoutCallingBackend() {
		sut.runQuery("r4", collection: "profiles/uid", queryJson: "{}")

		XCTAssertEqual(backend.runQueryCallCount, 0)
		XCTAssertEqual(emitter.queryFailures.first?.requestId, "r4")
		XCTAssertTrue(emitter.queryFailures.first?.error.error.hasPrefix("Invalid query:") ?? false)
	}
}

// MARK: - runCount

extension FirestoreTests {

	func test_runCount_emitsCountWithRequestId() {
		backend.queryCount = 42

		sut.runCount("c1", collection: "profiles", queryJson: #"{"where": [["stars", ">", 5]]}"#)

		XCTAssertEqual(backend.countQueryCallCount, 1)
		XCTAssertEqual(backend.lastQuerySpec?.filters.count, 1)
		XCTAssertEqual(emitter.countResults.count, 1)
		XCTAssertEqual(emitter.countResults.first?.requestId, "c1")
		XCTAssertEqual(emitter.countResults.first?.collection, "profiles")
		XCTAssertEqual(emitter.countResults.first?.count, 42)
	}

	func test_runCount_backendError_emitsQueryFailed() {
		backend.countQueryError = FirestoreFixtures.makeError("Offline")

		sut.runCount("c2", collection: "profiles", queryJson: "{}")

		XCTAssertEqual(emitter.queryFailures.first?.requestId, "c2")
		XCTAssertEqual(emitter.queryFailures.first?.error.error, "Offline")
		XCTAssertTrue(emitter.countResults.isEmpty)
	}

	func test_runCount_invalidSpec_failsWithoutCallingBackend() {
		sut.runCount("c3", collection: "profiles", queryJson: "not json")

		XCTAssertEqual(backend.countQueryCallCount, 0)
		XCTAssertEqual(emitter.queryFailures.first?.requestId, "c3")
	}
}

// MARK: - FirestoreQuerySpec

final class FirestoreQuerySpecTests: XCTestCase {

	func test_parse_emptySpec_hasNoClauses() throws {
		let spec = try FirestoreQuerySpec.parse("{}")

		XCTAssertTrue(spec.filters.isEmpty)
		XCTAssertTrue(spec.orders.isEmpty)
		XCTAssertNil(spec.limit)
	}

	func test_parse_everyClause() throws {
		let spec = try FirestoreQuerySpec.parse(#"""
			{"where": [["country", "==", "RO"], ["__name__", "in", ["a", "b"]], ["meta.level", "<=", 2]],
			"order_by": [["stars", "desc"], ["__name__", "asc"]], "limit": 100}
			"""#)

		XCTAssertEqual(spec.filters.map { $0.field }, ["country", "__name__", "meta.level"])
		XCTAssertEqual(spec.filters.map { $0.op }, ["==", "in", "<="])
		XCTAssertEqual(spec.filters[0].value as? String, "RO")
		XCTAssertEqual((spec.filters[1].value as? [Any])?.compactMap { $0 as? String }, ["a", "b"])
		XCTAssertEqual(spec.orders.map { $0.field }, ["stars", "__name__"])
		XCTAssertEqual(spec.orders.map { $0.descending }, [true, false])
		XCTAssertEqual(spec.limit, 100)
	}

	func test_parse_tellsNumberKindsApart() throws {
		let spec = try FirestoreQuerySpec.parse(
			#"{"where": [["a", "==", 1], ["b", "==", 1.5], ["c", "==", true], ["d", "==", null]]}"#)

		XCTAssertEqual(spec.filters[0].value as? Int64, 1)
		XCTAssertEqual(spec.filters[1].value as? Double, 1.5)
		XCTAssertEqual(spec.filters[2].value as? Bool, true)
		XCTAssertTrue(spec.filters[3].value is NSNull)
	}

	// JSONSerialization returns "a" and "b" as NSDecimalNumber, whose doubleValue is slightly off, and
	// "c" as an ordinary NSNumber, whose text is rounded.
	func test_parse_keepsEveryDigitOfADecimal() throws {
		let spec = try FirestoreQuerySpec.parse(#"""
			{"where": [["a", "==", 0.007374683022499085], ["b", "in", [0.032449533228875116]],
			["c", "==", 0.30000000000000004]]}
			"""#)

		XCTAssertEqual(spec.filters[0].value as? Double, 0.007374683022499085)
		XCTAssertEqual(spec.filters[1].value as? [Double], [0.032449533228875116])
		XCTAssertEqual(spec.filters[2].value as? Double, 0.30000000000000004)
	}

	func test_parse_rejectsInvalidSpecs() {
		let invalid = [
			"not json", "[]",
			#"{"select": []}"#,
			#"{"where": {}}"#,
			#"{"where": [["a", "=="]]}"#,
			#"{"where": [["", "==", 1]]}"#,
			#"{"where": [["a..b", "==", 1]]}"#,
			#"{"where": [["a", "!=", 1]]}"#,
			#"{"where": [["a", "<", null]]}"#,
			#"{"where": [["a", "in", []]]}"#,
			#"{"where": [["a", "in", [null]]]}"#,
			#"{"where": [["a", "==", [1]]]}"#,
			#"{"where": [["a", "==", {"b": 1}]]}"#,
			#"{"where": [["__name__", "==", ""]]}"#,
			#"{"where": [["__name__", "==", "a/b"]]}"#,
			#"{"where": [["__name__", "==", 5]]}"#,
			#"{"order_by": [["a", "up"]]}"#,
			#"{"order_by": [["a"]]}"#,
			#"{"limit": 0}"#, #"{"limit": -1}"#, #"{"limit": 1.5}"#, #"{"limit": true}"#,
			#"{"limit": "5"}"#, #"{"limit": 2147483648}"#
		]
		for json in invalid {
			XCTAssertThrowsError(try FirestoreQuerySpec.parse(json), json) { error in
				XCTAssertTrue(error.localizedDescription.hasPrefix("Invalid query:"), json)
			}
		}
	}

	func test_parse_capsInValues() {
		let values = (0...FirestoreQuerySpec.maxInValues).map { "\"id\($0)\"" }
		let atCap = #"{"where": [["__name__", "in", ["# + values.dropLast().joined(separator: ",") + "]]]}"
		let overCap = #"{"where": [["__name__", "in", ["# + values.joined(separator: ",") + "]]]}"

		XCTAssertNoThrow(try FirestoreQuerySpec.parse(atCap))
		XCTAssertThrowsError(try FirestoreQuerySpec.parse(overCap))
	}

	func test_isValidCollectionPath_followsSdkRules() {
		XCTAssertTrue(FirestoreQuerySpec.isValidCollectionPath("profiles"))
		XCTAssertTrue(FirestoreQuerySpec.isValidCollectionPath("a/b/c"))
		XCTAssertTrue(FirestoreQuerySpec.isValidCollectionPath("/profiles/"))
		XCTAssertFalse(FirestoreQuerySpec.isValidCollectionPath(""))
		XCTAssertFalse(FirestoreQuerySpec.isValidCollectionPath("a/b"))
		XCTAssertFalse(FirestoreQuerySpec.isValidCollectionPath("a//b/c"))
	}
}
