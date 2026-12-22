//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

// NOTE: This file intentionally does NOT import FirebaseDatabase. The live backend lives in
// LiveRealtimeDatabaseBackend.swift, which is a member of the module target only, so the test
// binary never references FirebaseDatabase symbols.

import Foundation

// MARK: - DatabaseValue

/// Data read from a Realtime Database location.
public struct DatabaseValue {
	/// Value in Foundation types (NSDictionary, NSArray, NSNumber, NSString), or nil.
	public let value: Any?
	public let exists: Bool

	public init(value: Any?, exists: Bool) {
		self.value = value
		self.exists = exists
	}
}

// MARK: - RealtimeDatabaseBackend

/// Abstracts every Firebase Realtime Database SDK call made by `RealtimeDatabase`.
///
/// - `LiveRealtimeDatabaseBackend` (module target only) is the production implementation.
/// - `MockRealtimeDatabaseBackend` (test target only) drives callbacks synchronously.
///
/// Paths are already validated and normalized ("" is the database root).
public protocol RealtimeDatabaseBackend: AnyObject {

	/// Writes `value` at `path`, replacing any data there; nil deletes it.
	func setValue(path: String, value: Any?, completion: @escaping (Error?) -> Void)

	/// Writes `value` under a new child key of `path`; `completion` receives the generated key
	/// ("" if none could be generated).
	func pushValue(path: String, value: Any?, completion: @escaping (String, Error?) -> Void)

	/// Updates the named children of `path`; keys may be relative paths.
	func updateChildren(path: String, values: [String: Any], completion: @escaping (Error?) -> Void)

	/// Reads the value at `path` once.
	func getValue(path: String, completion: @escaping (DatabaseValue?, Error?) -> Void)

	/// Deletes the data at `path`.
	func removeValue(path: String, completion: @escaping (Error?) -> Void)

	/// Listens to `path`; `onChange` receives the current value and every change, or an error
	/// after which the listener is no longer active.
	@discardableResult
	func addValueListener(path: String, onChange: @escaping (DatabaseValue?, Error?) -> Void) -> ListenerToken

	/// Detaches a listener added by `addValueListener`.
	func removeListener(token: ListenerToken)
}

// MARK: - RealtimeDatabase

/// Handles Firebase Realtime Database operations for the Firebase Godot plugin.
///
/// Each method maps 1-to-1 with a `FirebasePlugin` C++ method and reports results through the
/// `DatabaseSignalEmitting` protocol.
@objc final class RealtimeDatabase: NSObject {

	// MARK: - Properties

	private let backend: any RealtimeDatabaseBackend
	private let emitter: any DatabaseSignalEmitting

	/// Active listener tokens, keyed by normalized path.
	private var listenerTokens: [String: ListenerToken] = [:]

	/// Characters the Realtime Database does not allow in paths.
	private static let forbiddenPathCharacters = CharacterSet(charactersIn: ".#$[]")
		.union(.controlCharacters)

	// MARK: - Initialisation

	/// Testable initialiser — both collaborators are injected.
	init(emitter: any DatabaseSignalEmitting, backend: any RealtimeDatabaseBackend) {
		self.emitter = emitter
		self.backend = backend
		super.init()
	}

	/// Production initialiser called by `firebase_plugin.mm`.
	#if FIREBASE_PLUGIN_MODULE
	@objc convenience init(emitter: any DatabaseSignalEmitting) {
		self.init(emitter: emitter, backend: LiveRealtimeDatabaseBackend())
	}
	#endif

	// MARK: - Path helpers

	/// Removes leading and trailing slashes, so "/players/alice/" and "players/alice" match.
	static func normalizePath(_ path: String) -> String {
		path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
	}

	/// Returns why `path` is not a valid database path, or nil if it is valid.
	/// The SDK raises an Objective-C exception for invalid paths, so they are rejected up front.
	static func invalidPathReason(_ path: String) -> String? {
		if path.rangeOfCharacter(from: forbiddenPathCharacters) != nil {
			return "Invalid path '\(path)': paths must not contain '.', '#', '$', '[', ']' or control characters"
		}
		if path.contains("//") {
			return "Invalid path '\(path)': paths must not contain empty segments"
		}
		return nil
	}

	/// Last segment of `path`, or "" for the root.
	static func key(of path: String) -> String {
		path.split(separator: "/").last.map(String.init) ?? ""
	}

	private static func join(_ parent: String, _ key: String) -> String {
		parent.isEmpty ? key : "\(parent)/\(key)"
	}

	/// Normalizes `rawPath`; if it is invalid, reports the problem through `onInvalid` and returns nil.
	private func validPath(_ rawPath: String, onInvalid: (RealtimeDatabaseError) -> Void) -> String? {
		let path = Self.normalizePath(rawPath)
		if let reason = Self.invalidPathReason(path) {
			onInvalid(RealtimeDatabaseError(path: path, error: reason))
			return nil
		}
		return path
	}

	private func snapshot(path: String, value: Any?, exists: Bool) -> RealtimeDatabaseSnapshot {
		RealtimeDatabaseSnapshot(path: path, key: Self.key(of: path), value: value, exists: exists)
	}

	// MARK: - Write Operations

	/// Writes the request's value at the request's path.
	@objc func setValue(_ request: RealtimeDatabaseSnapshot) {
		guard let path = validPath(request.path, onInvalid: emitter.emitDatabaseWriteFailed) else { return }
		let value = request.valueAsObject()

		backend.setValue(path: path, value: value) { [weak self] (error: Error?) in
			guard let self else { return }
			if let error {
				self.emitter.emitDatabaseWriteFailed(
					RealtimeDatabaseError(path: path, error: error.localizedDescription))
			} else {
				self.emitter.emitDatabaseValueWritten(self.snapshot(path: path, value: value, exists: value != nil))
			}
		}
	}

	/// Writes the request's value under a new child key of the request's path.
	@objc func pushValue(_ request: RealtimeDatabaseSnapshot) {
		guard let parent = validPath(request.path, onInvalid: emitter.emitDatabaseWriteFailed) else { return }
		let value = request.valueAsObject()

		backend.pushValue(path: parent, value: value) { [weak self] (key: String, error: Error?) in
			guard let self else { return }
			let childPath = key.isEmpty ? parent : Self.join(parent, key)
			if let error {
				self.emitter.emitDatabaseWriteFailed(
					RealtimeDatabaseError(path: childPath, error: error.localizedDescription))
			} else {
				self.emitter.emitDatabaseValueWritten(self.snapshot(path: childPath, value: value, exists: value != nil))
			}
		}
	}

	/// Updates the children of the request's path named in its Dictionary value.
	@objc func updateChildren(_ request: RealtimeDatabaseSnapshot) {
		guard let path = validPath(request.path, onInvalid: emitter.emitDatabaseUpdateFailed) else { return }
		guard let values = request.valueAsObject() as? [String: Any] else {
			emitter.emitDatabaseUpdateFailed(
				RealtimeDatabaseError(path: path, error: "update_children requires a Dictionary of values"))
			return
		}
		if let invalid = values.keys.first(where: { Self.invalidPathReason(Self.normalizePath($0)) != nil }) {
			emitter.emitDatabaseUpdateFailed(
				RealtimeDatabaseError(path: path, error: Self.invalidPathReason(Self.normalizePath(invalid)) ?? ""))
			return
		}

		backend.updateChildren(path: path, values: values) { [weak self] (error: Error?) in
			guard let self else { return }
			if let error {
				self.emitter.emitDatabaseUpdateFailed(
					RealtimeDatabaseError(path: path, error: error.localizedDescription))
			} else {
				self.emitter.emitDatabaseChildrenUpdated(self.snapshot(path: path, value: values, exists: true))
			}
		}
	}

	/// Deletes the data at `rawPath`.
	@objc func removeValue(_ rawPath: String) {
		guard let path = validPath(rawPath, onInvalid: emitter.emitDatabaseRemoveFailed) else { return }

		backend.removeValue(path: path) { [weak self] (error: Error?) in
			guard let self else { return }
			if let error {
				self.emitter.emitDatabaseRemoveFailed(
					RealtimeDatabaseError(path: path, error: error.localizedDescription))
			} else {
				self.emitter.emitDatabaseValueRemoved(self.snapshot(path: path, value: nil, exists: false))
			}
		}
	}

	// MARK: - Read Operations

	/// Reads the value at `rawPath` once.
	@objc func getValue(_ rawPath: String) {
		guard let path = validPath(rawPath, onInvalid: emitter.emitDatabaseValueQueryFailed) else { return }

		backend.getValue(path: path) { [weak self] (result: DatabaseValue?, error: Error?) in
			guard let self else { return }
			if let error {
				self.emitter.emitDatabaseValueQueryFailed(
					RealtimeDatabaseError(path: path, error: error.localizedDescription))
				return
			}
			let result = result ?? DatabaseValue(value: nil, exists: false)
			self.emitter.emitDatabaseValueQueryCompleted(
				self.snapshot(path: path, value: result.value, exists: result.exists))
		}
	}

	// MARK: - Real-time Listeners

	/// Starts listening to `rawPath`. Tracking a path that is already tracked is a no-op.
	@objc func trackValue(_ rawPath: String) {
		guard let path = validPath(rawPath, onInvalid: emitter.emitDatabaseTrackingFailed) else { return }
		guard listenerTokens[path] == nil else { return }

		var failed = false
		let token = backend.addValueListener(path: path) { [weak self] (result: DatabaseValue?, error: Error?) in
			guard let self else { return }
			if let error {
				// The SDK cancels the listener after an error; forget it so tracking can restart.
				failed = true
				self.listenerTokens.removeValue(forKey: path)
				self.emitter.emitDatabaseTrackingFailed(
					RealtimeDatabaseError(path: path, error: error.localizedDescription))
				return
			}
			let result = result ?? DatabaseValue(value: nil, exists: false)
			self.emitter.emitDatabaseValueChanged(
				self.snapshot(path: path, value: result.value, exists: result.exists))
		}
		// An error may have been delivered synchronously, before the token was returned.
		if !failed {
			listenerTokens[path] = token
		}
	}

	/// Stops listening to `rawPath`. Does nothing if it is not tracked.
	@objc func stopTrackingValue(_ rawPath: String) {
		let path = Self.normalizePath(rawPath)
		if let token = listenerTokens.removeValue(forKey: path) {
			backend.removeListener(token: token)
		}
	}
}
