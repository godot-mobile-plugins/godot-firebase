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
