//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import FirebaseAuth
import Foundation
import UIKit
import XCTest

// MARK: - PendingCredentialTests

/// sign_in_with_pending_credential, and the Google credential that a link
/// refused with credential_already_in_use keeps: kept before the refusal goes
/// out, only for the user who asked, used once, and dropped by a sign-out, a
/// new Google flow or any sign-in that succeeds.
final class PendingCredentialTests: XCTestCase {

	private var emitter: MockAuthenticationEmitter!
	private var auth: MockAuth!
	private var googleSignIn: MockGoogleSignIn!
	private var anonymousUser: MockAuthUser!
	private var updatedCredential: AuthCredential!
	private var sut: Authentication!

	override func setUp() {
		super.setUp()
		emitter = MockAuthenticationEmitter()
		auth = MockAuth()
		googleSignIn = MockGoogleSignIn()
		anonymousUser = Fixtures.makeAnonymousUser()
		auth.currentUser = anonymousUser
		updatedCredential = Fixtures.makeGoogleCredential()
		sut = Fixtures.makeAuthentication(
			emitter: emitter,
			auth: auth,
			googleSignIn: googleSignIn
		)
	}

	override func tearDown() {
		sut = nil
		updatedCredential = nil
		anonymousUser = nil
		googleSignIn = nil
		auth = nil
		emitter = nil
		super.tearDown()
	}

	func test_signsInOnce_withTheCredentialFirebaseReturned() {
		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
		XCTAssertTrue(sut.hasPendingCredential())
		emitter.reset()

		sut.signInWithPendingCredential()

		XCTAssertEqual(auth.signInCredentials.count, 1)
		XCTAssertTrue(auth.signInCredentials.first === updatedCredential)
		XCTAssertEqual(emitter.signals, ["auth_success"])
		XCTAssertFalse(sut.hasPendingCredential())
	}

	func test_keepsTheLinksOwnCredential_whenFirebaseReturnsNoOther() {
		refuseLink(Fixtures.makeCredentialInUseError())

		sut.signInWithPendingCredential()

		XCTAssertEqual(anonymousUser.linkCredentials.count, 1)
		XCTAssertEqual(auth.signInCredentials.count, 1)
		XCTAssertTrue(auth.signInCredentials.first === anonymousUser.linkCredentials.first)
	}

	func test_keepsNothing_whenALinkFailsForAnotherReason() {
		refuseLink(Fixtures.makeAuthError(.networkError, "Network error."))

		XCTAssertFalse(sut.hasPendingCredential())
	}

	func test_keepsTheCredential_beforeReportingTheRefusedLink() {
		var keptWhenReported: Bool?
		emitter.onAuthError = { [unowned self] _ in keptWhenReported = self.sut.hasPendingCredential() }

		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))

		XCTAssertEqual(keptWhenReported, true)
	}

	func test_reportsNoPendingCredential_whenNoneIsKept() {
		sut.signInWithPendingCredential()

		assertFailed(code: "no_pending_credential", message: "No pending credential.")
		XCTAssertTrue(auth.signInCredentials.isEmpty)
	}

	func test_reportsAKeptCredentialThatFirebaseRefuses_withItsCode() {
		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
		emitter.reset()
		auth.signInWithCredentialError = Fixtures.makeAuthError(.userDisabled, "Disabled.")

		sut.signInWithPendingCredential()

		assertFailed(code: "user_disabled", message: "Disabled.")
	}

	func test_dropsTheCredential_onSignOut() {
		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))

		sut.signOut()

		XCTAssertFalse(sut.hasPendingCredential())
	}

	func test_dropsTheCredential_whenAGoogleFlowStarts() {
		let starts: [(String, () -> Void)] = [
			("sign_in_with_google", sut.signInWithGoogle),
			("link_anonymous_with_google", sut.linkAnonymousWithGoogle),
			("reauthenticate_with_google", sut.reauthenticateWithGoogle)
		]
		for (operation, start) in starts {
			googleSignIn.holdsCompletions = false
			refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
			XCTAssertTrue(sut.hasPendingCredential(), "kept before \(operation)")
			googleSignIn.holdsCompletions = true

			start()

			XCTAssertFalse(sut.hasPendingCredential(), "kept after \(operation) started")
		}
	}

	func test_dropsTheCredential_beforeAnotherSignInReportsItsSuccess() {
		let newUser = Fixtures.makeVerifiedUser()
		auth.onSignInCallback = { [unowned self] in self.auth.currentUser = newUser }
		var keptWhenReported: Bool?
		emitter.onAuthSuccess = { [unowned self] _ in keptWhenReported = self.sut.hasPendingCredential() }
		for (operation, signIn) in otherSignIns() {
			auth.currentUser = anonymousUser
			refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
			XCTAssertTrue(sut.hasPendingCredential(), "kept before \(operation)")
			// sign_in_anonymously needs nobody signed in, as after delete_current_user.
			auth.currentUser = nil
			keptWhenReported = nil

			signIn()

			XCTAssertEqual(keptWhenReported, false, "kept when \(operation) reported its success")
		}
	}

	func test_dropsACredentialKeptDuringAGoogleSignIn_beforeThatSignInReportsItsSuccess() {
		let googleUser = Fixtures.makeVerifiedUser()
		var keptDuringSignIn: Bool?
		// The anonymous user is still signed in and can link again until Firebase answers.
		auth.onSignInCallback = { [unowned self] in
			self.refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: self.updatedCredential))
			keptDuringSignIn = self.sut.hasPendingCredential()
			self.auth.currentUser = googleUser
		}
		var keptWhenReported: Bool?
		emitter.onAuthSuccess = { [unowned self] _ in keptWhenReported = self.sut.hasPendingCredential() }
		let googleSignIns: [(String, () -> Void)] = [
			("sign_in_with_google", sut.signInWithGoogle),
			("sign_in_with_pending_credential", sut.signInWithPendingCredential)
		]
		for (operation, signIn) in googleSignIns {
			auth.currentUser = anonymousUser
			refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
			keptDuringSignIn = nil
			keptWhenReported = nil

			signIn()

			XCTAssertEqual(keptDuringSignIn, true, "kept during \(operation)")
			XCTAssertEqual(keptWhenReported, false, "kept when \(operation) reported its success")
		}
	}

	func test_keepsTheCredential_whenAnotherSignInFails() {
		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
		auth.currentUser = nil
		auth.createUserError = Fixtures.makeAuthError(.networkError)
		auth.signInError = Fixtures.makeAuthError(.networkError)
		auth.signInAnonymouslyError = Fixtures.makeAuthError(.networkError)

		for (operation, signIn) in otherSignIns() {
			signIn()

			XCTAssertTrue(sut.hasPendingCredential(), "dropped by a failed \(operation)")
		}
	}

	func test_signsInWithTheCredential_afterDeleteCurrentUser() {
		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))
		sut.deleteCurrentUser()
		auth.currentUser = nil

		sut.signInWithPendingCredential()

		XCTAssertEqual(auth.signInCredentials.count, 1)
		XCTAssertTrue(auth.signInCredentials.first === updatedCredential)
	}

	func test_keepsNothing_fromARefusalAnsweredAfterAnotherGoogleFlowStarted() {
		anonymousUser.onLinkCallback = { [unowned self] in
			self.googleSignIn.holdsCompletions = true
			self.sut.signInWithGoogle()
		}

		refuseLink(Fixtures.makeCredentialInUseError(updatedCredential: updatedCredential))

		XCTAssertEqual(googleSignIn.pendingCompletions.count, 1)
		XCTAssertFalse(sut.hasPendingCredential())
	}

	// -----------------------------------------------------------------------
	// MARK: A link refused once another user, or nobody, is signed in
	// -----------------------------------------------------------------------

	func test_reportsUserMismatch_whenRefusedAfterAnotherUserSignedIn() {
		for refusal in [Fixtures.makeCredentialInUseError(), Fixtures.makeAuthError(.userDisabled)] {
			emitter.reset()

			refuseLink(refusal, onceSignedInAs: Fixtures.makeVerifiedUser())

			assertLinkFailed(code: "user_mismatch", message: "The signed-in user changed before the call ended.")
			XCTAssertFalse(sut.hasPendingCredential())
		}
	}

	func test_reportsNoUser_whenRefusedAfterTheUserSignedOut() {
		refuseLink(Fixtures.makeCredentialInUseError(), onceSignedInAs: nil)

		assertLinkFailed(code: "no_user", message: "No user signed in.")
		XCTAssertFalse(sut.hasPendingCredential())
	}

	func test_reportsFirebasesCode_whenFirebaseSignedTheUserOut() {
		let refusals: [(AuthErrorCode, String)] = [
			(.userDisabled, "user_disabled"),
			(.userNotFound, "user_not_found"),
			(.userTokenExpired, "user_token_expired"),
			(.invalidUserToken, "unknown")
		]
		for (refusal, code) in refusals {
			emitter.reset()

			refuseLink(Fixtures.makeAuthError(refusal, "Refused."), onceSignedInAs: nil)

			assertLinkFailed(code: code, message: "Refused.")
		}
	}

	// -----------------------------------------------------------------------
	// MARK: Helpers
	// -----------------------------------------------------------------------

	/// Links the anonymous user with Google; Firebase refuses with the given error.
	private func refuseLink(_ error: Error) {
		anonymousUser.linkError = error
		sut.linkAnonymousWithGoogle()
	}

	/// The same, but before Firebase answers `newUser` signs in or, when it is
	/// nil, the anonymous user is signed out.
	private func refuseLink(_ error: Error, onceSignedInAs newUser: MockAuthUser?) {
		auth.currentUser = anonymousUser
		anonymousUser.onLinkCallback = { [unowned self] in self.auth.currentUser = newUser }
		refuseLink(error)
	}

	/// The sign-ins without Google, by the names GDScript calls them by.
	private func otherSignIns() -> [(String, () -> Void)] {
		return [
			("create_user", { [unowned self] in self.sut.createUser("user@example.com", password: "password") }),
			("sign_in", { [unowned self] in self.sut.signIn("user@example.com", password: "password") }),
			("sign_in_anonymously", sut.signInAnonymously)
		]
	}

	/// Checks that sign_in_with_pending_credential reported one auth_error, then
	/// failed on auth_failure with the same message.
	private func assertFailed(
		code: String,
		message: String,
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		let record = AuthErrorRecord(operation: "sign_in_with_pending_credential", code: code, message: message)
		XCTAssertEqual(emitter.authErrors, [record], file: file, line: line)
		XCTAssertEqual(emitter.signals, ["auth_error", "auth_failure"], file: file, line: line)
		XCTAssertEqual(emitter.authFailureErrors, [message], file: file, line: line)
	}

	/// Checks that link_anonymous_with_google reported one auth_error, then failed
	/// on link_with_google_failure with the same message.
	private func assertLinkFailed(
		code: String,
		message: String,
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		let record = AuthErrorRecord(operation: "link_anonymous_with_google", code: code, message: message)
		XCTAssertEqual(emitter.authErrors, [record], file: file, line: line)
		XCTAssertEqual(emitter.signals, ["auth_error", "link_with_google_failure"], file: file, line: line)
		XCTAssertEqual(emitter.linkFailureErrors, [message], file: file, line: line)
	}
}
