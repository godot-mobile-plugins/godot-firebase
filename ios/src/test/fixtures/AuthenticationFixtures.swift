//
// © 2026-present Firebase Team https://github.com/firebase-team
//

@testable import firebase_plugin    // adjust to your actual module name
import FirebaseAuth
import Foundation
import GoogleSignIn
import UIKit

// MARK: - AuthErrorRecord

/// One auth_error payload, as the emitter received it.
struct AuthErrorRecord: Equatable {
	let operation: String
	let code: String
	let message: String
}

// MARK: - MockAuthenticationEmitter

/// Captures every signal emitted by Authentication so tests can assert on it
/// without needing a live Godot object.
final class MockAuthenticationEmitter: NSObject, SignalEmitting {

	private(set) var authSuccessUsers: [GodotFirebaseUser] = []
	private(set) var authFailureErrors: [String] = []
	private(set) var linkSuccessUsers: [GodotFirebaseUser] = []
	private(set) var linkFailureErrors: [String] = []
	private(set) var signOutSuccessValues: [Bool] = []
	private(set) var passwordResetSentValues: [Bool] = []
	private(set) var emailVerificationSentValues: [Bool] = []
	private(set) var userDeletedValues: [Bool] = []
	private(set) var authErrors: [AuthErrorRecord] = []
	private(set) var reauthenticateSuccessUsers: [GodotFirebaseUser] = []
	private(set) var reauthenticateFailureErrors: [String] = []

	/// The auth signals in the order they went out, by their GDScript names.
	private(set) var signals: [String] = []

	/// Called with each auth_error as it goes out, so a test can check the state at that moment.
	var onAuthError: ((AuthErrorRecord) -> Void)?

	/// The same for each auth_success.
	var onAuthSuccess: ((GodotFirebaseUser) -> Void)?

	var lastAuthSuccess: GodotFirebaseUser? { authSuccessUsers.last }
	var lastAuthFailure: String? { authFailureErrors.last }
	var lastLinkSuccess: GodotFirebaseUser? { linkSuccessUsers.last }
	var lastLinkFailure: String? { linkFailureErrors.last }
	var lastSignOutSuccess: Bool? { signOutSuccessValues.last }
	var lastPasswordResetSent: Bool? { passwordResetSentValues.last }
	var lastEmailVerificationSent: Bool? { emailVerificationSentValues.last }
	var lastUserDeleted: Bool? { userDeletedValues.last }
	var lastReauthenticateSuccess: GodotFirebaseUser? { reauthenticateSuccessUsers.last }
	var lastReauthenticateFailure: String? { reauthenticateFailureErrors.last }

	func reset() {
		authSuccessUsers = []
		authFailureErrors = []
		linkSuccessUsers = []
		linkFailureErrors = []
		signOutSuccessValues = []
		passwordResetSentValues = []
		emailVerificationSentValues = []
		userDeletedValues = []
		authErrors = []
		reauthenticateSuccessUsers = []
		reauthenticateFailureErrors = []
		signals = []
	}

	func emitAuthSuccess(_ user: GodotFirebaseUser) {
		authSuccessUsers.append(user)
		signals.append("auth_success")
		onAuthSuccess?(user)
	}

	func emitAuthFailure(_ error: String) {
		authFailureErrors.append(error)
		signals.append("auth_failure")
	}

	func emitLinkSuccess(_ user: GodotFirebaseUser) {
		linkSuccessUsers.append(user)
		signals.append("link_with_google_success")
	}

	func emitLinkFailure(_ error: String) {
		linkFailureErrors.append(error)
		signals.append("link_with_google_failure")
	}

	func emitSignOutSuccess(_ success: Bool) {
		signOutSuccessValues.append(success)
		signals.append("sign_out_success")
	}

	func emitPasswordResetSent(_ success: Bool) {
		passwordResetSentValues.append(success)
		signals.append("password_reset_sent")
	}

	func emitEmailVerificationSent(_ success: Bool) {
		emailVerificationSentValues.append(success)
		signals.append("email_verification_sent")
	}

	func emitUserDeleted(_ success: Bool) {
		userDeletedValues.append(success)
		signals.append("user_deleted")
	}

	func emitAuthError(_ operation: String, code: String, message: String) {
		let record = AuthErrorRecord(operation: operation, code: code, message: message)
		authErrors.append(record)
		signals.append("auth_error")
		onAuthError?(record)
	}

	func emitReauthenticateSuccess(_ user: GodotFirebaseUser) {
		reauthenticateSuccessUsers.append(user)
		signals.append("reauthenticate_success")
	}

	func emitReauthenticateFailure(_ error: String) {
		reauthenticateFailureErrors.append(error)
		signals.append("reauthenticate_failure")
	}

	// Firestore signals — no-ops; MockAuthenticationEmitter is used only in
	// auth tests and does not need to capture Firestore signals.
	func emitDocumentWritten(_ document: FirestoreDocument) {}
	func emitDocumentWriteFailed(_ error: FirestoreError) {}
	func emitDocumentUpdated(_ document: FirestoreDocument) {}
	func emitDocumentUpdateFailed(_ error: FirestoreError) {}
	func emitDocumentDeleted(_ document: FirestoreDocument) {}
	func emitDocumentDeleteFailed(_ error: FirestoreError) {}
	func emitDocumentChanged(_ result: FirestoreDocument) {}
	func emitDocumentQueryCompleted(_ result: FirestoreDocument) {}
	func emitDocumentQueryFailed(_ error: FirestoreError) {}
	func emitCollectionQueryCompleted(_ result: FirestoreResult) {}
	func emitCollectionQueryFailed(_ error: FirestoreError) {}
	func emitQueryCompleted(_ requestId: String, result: FirestoreResult) {}
	func emitCountCompleted(_ requestId: String, collection: String, count: Int64) {}
	func emitQueryFailed(_ requestId: String, error: FirestoreError) {}
}

// MARK: - MockAuthUser

/// In-memory implementation of AuthUserProviding.
/// All completion handlers are called synchronously with pre-configured results.
final class MockAuthUser: AuthUserProviding {

	var uid: String
	var displayName: String?
	var email: String?
	var photoURL: URL?
	var isEmailVerified: Bool
	var isAnonymous: Bool
	var providerIDs: [String]

	/// Set before the test calls sendVerificationEmail.
	var sendEmailVerificationError: Error?

	/// Set before the test calls deleteCurrentUser.
	var deleteError: Error?

	/// Set before the test exercises a Google linking flow.
	/// nil = link succeeds; non-nil = link fails with this error.
	var linkError: Error?

	/// Set before the test exercises reauthenticateWithGoogle.
	/// nil = re-authentication succeeds; non-nil = it fails with this error.
	var reauthenticateError: Error?

	/// The credentials link and reauthenticate received, in order.
	private(set) var linkCredentials: [AuthCredential] = []
	private(set) var reauthenticateCredentials: [AuthCredential] = []

	init(
		uid: String = "uid-default",
		displayName: String? = "Test User",
		email: String? = "test@example.com",
		photoURL: URL? = nil,
		isEmailVerified: Bool = true,
		isAnonymous: Bool = false,
		providerIDs: [String] = []
	) {
		self.uid = uid
		self.displayName = displayName
		self.email = email
		self.photoURL = photoURL
		self.isEmailVerified = isEmailVerified
		self.isAnonymous = isAnonymous
		self.providerIDs = providerIDs
	}

	func sendEmailVerification(completion: ((Error?) -> Void)?) {
		completion?(sendEmailVerificationError)
	}

	func delete(completion: ((Error?) -> Void)?) {
		completion?(deleteError)
	}

	/// Called by Authentication.linkWithGoogle(idToken:accessToken:uid:generation:)
	/// and reauthenticate(idToken:accessToken:uid:).  Both ignore the
	/// AuthDataResult and read auth.currentUser again in the completion, so we
	/// always pass nil for the result object.
	///
	/// onLinkCallback and onReauthenticateCallback fire before the completion,
	/// so a test can change the owning MockAuth's currentUser while Firebase
	/// still works: to the linked user, to another user or to nil.
	var onLinkCallback: (() -> Void)?
	var onReauthenticateCallback: (() -> Void)?

	func link(with credential: AuthCredential, completion: ((AuthDataResult?, Error?) -> Void)?) {
		linkCredentials.append(credential)
		onLinkCallback?()
		completion?(nil, linkError)
	}

	func reauthenticate(with credential: AuthCredential, completion: ((AuthDataResult?, Error?) -> Void)?) {
		reauthenticateCredentials.append(credential)
		onReauthenticateCallback?()
		completion?(nil, reauthenticateError)
	}
}

// MARK: - MockAuth

/// In-memory implementation of AuthProviding.
/// All async operations invoke their completion synchronously so tests remain
/// single-threaded and need no XCTestExpectation.
final class MockAuth: AuthProviding {

	/// The user returned by currentUser.
	///
	/// For the Google sign-in and link flows, Authentication reads this
	/// property again inside the credential completion handler.  Tests must
	/// therefore set currentUser to the desired post-sign-in user *before*
	/// triggering signInWithGoogle() or linkAnonymousWithGoogle(), not after.
	var currentUser: AuthUserProviding?

	var createUserError: Error?
	var signInError: Error?
	var signInAnonymouslyError: Error?

	/// Called before createUser or any sign-in completes, so a test can set currentUser to the new
	/// user, or link the old one, while Firebase still works.
	var onSignInCallback: (() -> Void)?

	/// When nil, signIn(with:credential:) succeeds (completion called with
	/// nil error).  Authentication then calls getCurrentUser() immediately,
	/// so currentUser must already reflect the post-sign-in state.
	var signInWithCredentialError: Error?

	/// The credentials signIn(with:) received, in order.
	private(set) var signInCredentials: [AuthCredential] = []

	var signOutError: Error?
	var sendPasswordResetError: Error?

	func createUser(
		withEmail email: String,
		password: String,
		completion: ((AuthDataResult?, Error?) -> Void)?
	) {
		onSignInCallback?()
		completion?(nil, createUserError)
	}

	func signIn(
		withEmail email: String,
		password: String,
		completion: ((AuthDataResult?, Error?) -> Void)?
	) {
		onSignInCallback?()
		completion?(nil, signInError)
	}

	func signInAnonymously(completion: ((AuthDataResult?, Error?) -> Void)?) {
		onSignInCallback?()
		completion?(nil, signInAnonymouslyError)
	}

	func signIn(with credential: AuthCredential, completion: ((AuthDataResult?, Error?) -> Void)?) {
		signInCredentials.append(credential)
		onSignInCallback?()
		completion?(nil, signInWithCredentialError)
	}

	func signOut() throws {
		if let error = signOutError { throw error }
	}

	func sendPasswordReset(withEmail email: String, completion: ((Error?) -> Void)?) {
		completion?(sendPasswordResetError)
	}
}

// MARK: - MockGoogleSignIn

/// In-memory implementation of GoogleSignInProviding.
final class MockGoogleSignIn: GoogleSignInProviding {

	/// The token delivered to the completion.  Set to nil to simulate a
	/// missing-ID-token failure.
	var idToken: String? = "mock-id-token"
	var accessToken: String = "mock-access-token"

	/// When non-nil, delivers this error instead of tokens.
	var signInError: Error?

	/// Returned by prepareSignIn(): nil means Google Sign-In is ready.
	var prepareProblem: String?

	/// When true, signIn keeps its completion in pendingCompletions instead of
	/// calling it, like a sheet that is still open.  It keeps every completion,
	/// while GIDSignIn remembers only the newest.
	var holdsCompletions = false

	private(set) var pendingCompletions: [(String?, String, Error?) -> Void] = []
	private(set) var signInCalls = 0
	private(set) var didSignOut = false

	func prepareSignIn() -> String? {
		prepareProblem
	}

	func signIn(
		withPresenting viewController: UIViewController,
		completion: @escaping (_ idToken: String?, _ accessToken: String, _ error: Error?) -> Void
	) {
		signInCalls += 1
		if holdsCompletions {
			pendingCompletions.append(completion)
		} else if let error = signInError {
			completion(nil, "", error)
		} else {
			completion(idToken, accessToken, nil)
		}
	}

	func signOut() {
		didSignOut = true
	}
}

// MARK: - Fixtures

enum Fixtures {

	// MARK: Users

	static func makeVerifiedUser(
		uid: String = "uid-verified-001",
		email: String = "verified@example.com"
	) -> MockAuthUser {
		MockAuthUser(
			uid: uid,
			displayName: "Verified User",
			email: email,
			photoURL: URL(string: "https://example.com/photo.jpg"),
			isEmailVerified: true,
			isAnonymous: false
		)
	}

	static func makeAnonymousUser(uid: String = "uid-anon-002") -> MockAuthUser {
		MockAuthUser(
			uid: uid,
			displayName: nil,
			email: nil,
			photoURL: nil,
			isEmailVerified: false,
			isAnonymous: true
		)
	}

	static func makeUnverifiedUser(
		uid: String = "uid-unverified-003",
		email: String = "unverified@example.com"
	) -> MockAuthUser {
		MockAuthUser(
			uid: uid,
			displayName: "Unverified User",
			email: email,
			isEmailVerified: false,
			isAnonymous: false
		)
	}

	// MARK: Authentication SUT factory

	/// auth and googleSignIn are typed as protocols so callers can pass any
	/// conforming type — e.g. MockAuthSettingUserOnSignIn — without a cast.
	static func makeAuthentication(
		emitter: MockAuthenticationEmitter = MockAuthenticationEmitter(),
		auth: any AuthProviding = MockAuth(),
		googleSignIn: any GoogleSignInProviding = MockGoogleSignIn(),
		viewController: UIViewController? = UIViewController()
	) -> Authentication {
		Authentication(
			emitter: emitter,
			auth: auth,
			googleSignIn: googleSignIn,
			viewController: viewController
		)
	}

	// MARK: Credentials

	/// A Google credential, built without a Firebase app.  Its tokens can't be
	/// read back, so tests tell credentials apart by identity.
	static func makeGoogleCredential(
		idToken: String = "updated-id-token",
		accessToken: String = "updated-access-token"
	) -> AuthCredential {
		GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
	}

	// MARK: Errors

	static func makeError(_ message: String = "Test error") -> NSError {
		NSError(domain: "com.test.firebase", code: -1, userInfo: [NSLocalizedDescriptionKey: message])
	}

	/// A failure as Firebase Auth delivers it.  Built from the domain and code,
	/// because an AuthErrorCode bridged to NSError gets another domain.
	static func makeAuthError(_ code: AuthErrorCode, _ message: String = "Test error") -> NSError {
		NSError(domain: AuthErrors.domain, code: code.rawValue, userInfo: [NSLocalizedDescriptionKey: message])
	}

	/// Firebase's answer to a link with a Google account that belongs to another
	/// user.  It carries the credential to sign in to that account with, when given.
	static func makeCredentialInUseError(updatedCredential: AuthCredential? = nil) -> NSError {
		var userInfo: [String: Any] = [NSLocalizedDescriptionKey: "In use."]
		if let updatedCredential {
			userInfo[AuthErrors.userInfoUpdatedCredentialKey] = updatedCredential
		}
		return NSError(domain: AuthErrors.domain, code: AuthErrorCode.credentialAlreadyInUse.rawValue, userInfo: userInfo)
	}

	/// A failure as Google Sign-In delivers it.
	static func makeGoogleSignInError(_ code: GIDSignInError.Code, _ message: String = "Test error") -> NSError {
		NSError(domain: kGIDSignInErrorDomain, code: code.rawValue, userInfo: [NSLocalizedDescriptionKey: message])
	}
}
