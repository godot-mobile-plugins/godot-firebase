//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import XCTest

final class RealtimeDatabaseTests: XCTestCase {

	var emitter: MockDatabaseEmitter!
	var backend: MockRealtimeDatabaseBackend!
	var sut: RealtimeDatabase!

	override func setUp() {
		super.setUp()
		emitter = MockDatabaseEmitter()
		backend = MockRealtimeDatabaseBackend()
		sut = RealtimeDatabase(emitter: emitter, backend: backend)
	}

	override func tearDown() {
		sut = nil
		backend = nil
		emitter = nil
		super.tearDown()
	}

	private func request(_ path: String, _ value: Any?) -> RealtimeDatabaseSnapshot {
		RealtimeDatabaseFixtures.request(path: path, value: value)
	}

	// MARK: - Path helpers

	func test_normalizePath_stripsSurroundingSlashes() {
		XCTAssertEqual(RealtimeDatabase.normalizePath("/players/alice/"), "players/alice")
		XCTAssertEqual(RealtimeDatabase.normalizePath("/"), "")
	}

	func test_invalidPathReason_rejectsForbiddenCharacters() {
		for path in ["a.b", "a#b", "a$b", "a[b", "a]b", "a//b"] {
			XCTAssertNotNil(RealtimeDatabase.invalidPathReason(path), path)
		}
		XCTAssertNil(RealtimeDatabase.invalidPathReason("players/alice"))
		XCTAssertNil(RealtimeDatabase.invalidPathReason(""))
	}

	func test_key_isLastSegment() {
		XCTAssertEqual(RealtimeDatabase.key(of: "players/alice"), "alice")
		XCTAssertEqual(RealtimeDatabase.key(of: ""), "")
	}

	// MARK: - setValue

	func test_setValue_writesAtNormalizedPath() {
		sut.setValue(request("/players/alice/", 42))

		XCTAssertEqual(backend.setCalls.count, 1)
		XCTAssertEqual(backend.setCalls.first?.path, "players/alice")
		XCTAssertEqual(backend.setCalls.first?.value as? NSNumber, 42)
	}

	func test_setValue_emitsValueWritten_onSuccess() {
		sut.setValue(request("players/alice", "ready"))

		let snapshot = try? XCTUnwrap(emitter.valuesWritten.first)
		XCTAssertEqual(emitter.valuesWritten.count, 1)
		XCTAssertEqual(snapshot?.path, "players/alice")
		XCTAssertEqual(snapshot?.key, "alice")
		XCTAssertEqual(snapshot?.valueAsObject() as? String, "ready")
		XCTAssertEqual(snapshot?.exists, true)
	}

	func test_setValue_passesNilForNullValue() {
		sut.setValue(request("players/alice", nil))

		XCTAssertNil(backend.setCalls.first?.value)
		XCTAssertEqual(emitter.valuesWritten.first?.exists, false)
	}

	func test_setValue_emitsWriteFailed_onError() {
		backend.error = RealtimeDatabaseFixtures.permissionDenied

		sut.setValue(request("players/alice", 1))

		XCTAssertTrue(emitter.valuesWritten.isEmpty)
		XCTAssertEqual(emitter.writeFailures.first?.path, "players/alice")
		XCTAssertEqual(emitter.writeFailures.first?.error, "Permission denied")
	}

	func test_setValue_rejectsInvalidPath_withoutCallingBackend() {
		sut.setValue(request("bad.path", 1))

		XCTAssertTrue(backend.setCalls.isEmpty)
		XCTAssertEqual(emitter.writeFailures.count, 1)
		XCTAssertEqual(emitter.writeFailures.first?.path, "bad.path")
	}

	func test_setValue_convertsNestedValues() {
		sut.setValue(request("players/alice", ["score": 3, "tags": ["a", "b"], "active": true]))

		let value = backend.setCalls.first?.value as? [String: Any]
		XCTAssertEqual(value?["score"] as? NSNumber, 3)
		XCTAssertEqual(value?["tags"] as? [String], ["a", "b"])
		XCTAssertEqual(value?["active"] as? Bool, true)
	}

	// MARK: - pushValue

	func test_pushValue_reportsGeneratedKeyAndChildPath() {
		backend.generatedKey = "-Nxyz"

		sut.pushValue(request("messages", "hello"))

		XCTAssertEqual(backend.pushCalls.first?.path, "messages")
		XCTAssertEqual(emitter.valuesWritten.first?.path, "messages/-Nxyz")
		XCTAssertEqual(emitter.valuesWritten.first?.key, "-Nxyz")
	}

	func test_pushValue_atRoot_usesKeyAsPath() {
		backend.generatedKey = "-Nroot"

		sut.pushValue(request("", 1))

		XCTAssertEqual(emitter.valuesWritten.first?.path, "-Nroot")
	}

	func test_pushValue_emitsWriteFailed_withChildPath() {
		backend.error = RealtimeDatabaseFixtures.permissionDenied
		backend.generatedKey = "-Nxyz"

		sut.pushValue(request("messages", "hello"))

		XCTAssertEqual(emitter.writeFailures.first?.path, "messages/-Nxyz")
	}

	// MARK: - updateChildren

	func test_updateChildren_passesValues_andEmitsChildrenUpdated() {
		sut.updateChildren(request("players/alice", ["score": 10, "stats/level": 2]))

		XCTAssertEqual(backend.updateCalls.first?.path, "players/alice")
		XCTAssertEqual(backend.updateCalls.first?.values["score"] as? NSNumber, 10)
		XCTAssertEqual(backend.updateCalls.first?.values["stats/level"] as? NSNumber, 2)
		XCTAssertEqual(emitter.childrenUpdated.count, 1)
	}

	func test_updateChildren_rejectsNonDictionaryValue() {
		sut.updateChildren(request("players/alice", 5))

		XCTAssertTrue(backend.updateCalls.isEmpty)
		XCTAssertEqual(emitter.updateFailures.count, 1)
	}

	func test_updateChildren_rejectsInvalidChildKey() {
		sut.updateChildren(request("players/alice", ["bad.key": 1]))

		XCTAssertTrue(backend.updateCalls.isEmpty)
		XCTAssertEqual(emitter.updateFailures.count, 1)
	}

	func test_updateChildren_emitsUpdateFailed_onError() {
		backend.error = RealtimeDatabaseFixtures.permissionDenied

		sut.updateChildren(request("players/alice", ["score": 1]))

		XCTAssertEqual(emitter.updateFailures.first?.error, "Permission denied")
	}

	// MARK: - getValue

	func test_getValue_emitsQueryCompleted_withValue() {
		backend.storedValue = DatabaseValue(value: ["score": 3], exists: true)

		sut.getValue("players/alice")

		let snapshot = emitter.queryResults.first
		XCTAssertEqual(snapshot?.exists, true)
		XCTAssertEqual((snapshot?.valueAsObject() as? [String: Any])?["score"] as? NSNumber, 3)
	}

	func test_getValue_reportsMissingLocation() {
		sut.getValue("players/ghost")

		XCTAssertEqual(emitter.queryResults.first?.exists, false)
		XCTAssertNil(emitter.queryResults.first?.valueAsObject())
	}

	func test_getValue_emitsQueryFailed_onError() {
		backend.error = RealtimeDatabaseFixtures.permissionDenied

		sut.getValue("players/alice")

		XCTAssertTrue(emitter.queryResults.isEmpty)
		XCTAssertEqual(emitter.queryFailures.count, 1)
	}

	// MARK: - removeValue

	func test_removeValue_emitsValueRemoved() {
		sut.removeValue("players/alice")

		XCTAssertEqual(backend.removeCalls, ["players/alice"])
		XCTAssertEqual(emitter.valuesRemoved.first?.exists, false)
	}

	func test_removeValue_emitsRemoveFailed_onError() {
		backend.error = RealtimeDatabaseFixtures.permissionDenied

		sut.removeValue("players/alice")

		XCTAssertEqual(emitter.removeFailures.count, 1)
	}

	// MARK: - Tracking

	func test_trackValue_emitsValueChanged_onEachChange() {
		sut.trackValue("players/alice")
		backend.fire(path: "players/alice", value: 1)
		backend.fire(path: "players/alice", value: 2)

		XCTAssertEqual(emitter.valuesChanged.count, 2)
		XCTAssertEqual(emitter.valuesChanged.last?.valueAsObject() as? NSNumber, 2)
	}

	func test_trackValue_twice_attachesOneListener() {
		sut.trackValue("players/alice")
		sut.trackValue("/players/alice")

		XCTAssertEqual(backend.addListenerCalls.count, 1)
	}

	func test_stopTrackingValue_removesListener() {
		sut.trackValue("players/alice")
		sut.stopTrackingValue("players/alice/")

		XCTAssertEqual(backend.removedTokens, ["players/alice"])
	}

	func test_stopTrackingValue_untrackedPath_isNoOp() {
		sut.stopTrackingValue("players/alice")

		XCTAssertTrue(backend.removedTokens.isEmpty)
	}

	func test_trackingError_emitsTrackingFailed_andAllowsRetracking() {
		sut.trackValue("players/alice")
		backend.fireError(path: "players/alice")
		sut.trackValue("players/alice")

		XCTAssertEqual(emitter.trackingFailures.count, 1)
		XCTAssertEqual(backend.addListenerCalls.count, 2)
	}

	func test_synchronousTrackingError_doesNotKeepToken() {
		backend.failListenerImmediately = true

		sut.trackValue("players/alice")
		sut.trackValue("players/alice")

		XCTAssertEqual(emitter.trackingFailures.count, 2)
		XCTAssertEqual(backend.addListenerCalls.count, 2)
	}

	// MARK: - Models

	func test_snapshot_roundTripsValues() {
		let snapshot = RealtimeDatabaseSnapshot(
			path: "a/b", key: "b", value: ["list": [1, 2.5, "x"], "flag": false, "name": "Zoë"], exists: true)

		let value = snapshot.valueAsObject() as? [String: Any]
		let list = value?["list"] as? [Any]
		XCTAssertEqual(list?[0] as? NSNumber, 1)
		XCTAssertEqual(list?[1] as? Double, 2.5)
		XCTAssertEqual(list?[2] as? String, "x")
		XCTAssertEqual(value?["flag"] as? Bool, false)
		XCTAssertEqual(value?["name"] as? String, "Zoë")
		XCTAssertEqual(snapshot.path, "a/b")
		XCTAssertEqual(snapshot.key, "b")
	}

	func test_error_storesPathAndMessage() {
		let error = RealtimeDatabaseError(path: "a/b", error: "Denied")

		XCTAssertEqual(error.path, "a/b")
		XCTAssertEqual(error.error, "Denied")
	}

	func test_nilKey_becomesEmptyString() {
		XCTAssertEqual(RealtimeDatabaseSnapshot(path: "", key: nil, value: nil, exists: false).key, "")
	}
}
