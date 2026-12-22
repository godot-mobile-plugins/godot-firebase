//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

// This file is a member of the MODULE TARGET ONLY — not the test target — so the test binary
// never links against FirebaseDatabase symbols.

import FirebaseCore
import FirebaseDatabase

// MARK: - LiveRealtimeDatabaseBackend

/// Production `RealtimeDatabaseBackend` that delegates every call to the Firebase Realtime
/// Database SDK.
final class LiveRealtimeDatabaseBackend: RealtimeDatabaseBackend {

	/// Error reported when the Firebase configuration has no database URL. `Database.database()`
	/// would raise an Objective-C exception in that case, so it is checked first.
	private static let missingURLError = NSError(
		domain: "FirebasePlugin.RealtimeDatabase", code: 1,
		userInfo: [NSLocalizedDescriptionKey:
			"Realtime Database is not configured: DATABASE_URL is missing from GoogleService-Info.plist"])

	/// Created on first use, so apps that do not use the Realtime Database never initialize it.
	private lazy var database: Database? = {
		guard let app = FirebaseApp.app(), app.options.databaseURL != nil else { return nil }
		return Database.database(app: app)
	}()

	/// Active observers by listener token key.
	private var observers: [String: (DatabaseReference, DatabaseHandle)] = [:]
	private var nextListenerId = 0

	private func reference(_ path: String) -> DatabaseReference? {
		guard let database else { return nil }
		return path.isEmpty ? database.reference() : database.reference(withPath: path)
	}

	func setValue(path: String, value: Any?, completion: @escaping (Error?) -> Void) {
		guard let ref = reference(path) else { return completion(Self.missingURLError) }
		ref.setValue(value) { error, _ in completion(error) }
	}

	func pushValue(path: String, value: Any?, completion: @escaping (String, Error?) -> Void) {
		guard let ref = reference(path) else { return completion("", Self.missingURLError) }
		let child = ref.childByAutoId()
		let key = child.key ?? ""
		child.setValue(value) { error, _ in completion(key, error) }
	}

	func updateChildren(path: String, values: [String: Any], completion: @escaping (Error?) -> Void) {
		guard let ref = reference(path) else { return completion(Self.missingURLError) }
		ref.updateChildValues(values) { error, _ in completion(error) }
	}

	func getValue(path: String, completion: @escaping (DatabaseValue?, Error?) -> Void) {
		guard let ref = reference(path) else { return completion(nil, Self.missingURLError) }
		ref.getData { error, snapshot in
			if let error {
				completion(nil, error)
			} else {
				completion(snapshot.map { DatabaseValue(value: $0.value, exists: $0.exists()) }, nil)
			}
		}
	}

	func removeValue(path: String, completion: @escaping (Error?) -> Void) {
		guard let ref = reference(path) else { return completion(Self.missingURLError) }
		ref.removeValue { error, _ in completion(error) }
	}

	@discardableResult
	func addValueListener(path: String, onChange: @escaping (DatabaseValue?, Error?) -> Void) -> ListenerToken {
		nextListenerId += 1
		let token = ListenerToken(key: "\(path)#\(nextListenerId)")
		guard let ref = reference(path) else {
			onChange(nil, Self.missingURLError)
			return token
		}
		let handle = ref.observe(.value, with: { snapshot in
			onChange(DatabaseValue(value: snapshot.value, exists: snapshot.exists()), nil)
		}, withCancel: { [weak self] error in
			self?.observers.removeValue(forKey: token.key)
			onChange(nil, error)
		})
		observers[token.key] = (ref, handle)
		return token
	}

	func removeListener(token: ListenerToken) {
		if let (ref, handle) = observers.removeValue(forKey: token.key) {
			ref.removeObserver(withHandle: handle)
		}
	}
}
