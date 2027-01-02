//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import FirebaseAuth
import Foundation
import GoogleSignIn
import UIKit
import XCTest

// MARK: - ReauthenticationTests

/// reauthenticate_with_google: the signed-in user confirms their Google account
/// again, and the result goes out on reauthenticate_success or, after
/// auth_error, on reauthenticate_failure.
final class ReauthenticationTests: XCTestCase {

	private var emitter: MockAuthenticationEmitter!
	private var auth: MockAuth!
	private var googleSignIn: MockGoogleSignIn!
	private var user: MockAuthUser!
	private var sut: Authentication!

	override func setUp() {
		super.setUp()
		emitter = MockAuthenticationEmitter()
		auth = MockAuth()
		googleSignIn = MockGoogleSignIn()
		user = Fixtures.makeVerifiedUser()
		auth.currentUser = user
		sut = Fixtures.makeAuthentication(
			emitter: emitter,
			auth: auth,
			googleSignIn: googleSignIn
		)
	}

	override func tearDown() {
		sut = nil
		user = nil
		googleSignIn = nil
		auth = nil
		emitter = nil
		super.tearDown()
	}

	func test_reauthenticates_withTheChosenGoogleAccount() {
		sut.reauthenticateWithGoogle()

		XCTAssertEqual(googleSignIn.signInCalls, 1)
		XCTAssertEqual(user.reauthenticateCredentials.map(\.provider), ["google.com"])
		XCTAssertEqual(emitter.signals, ["reauthenticate_success"])
		XCTAssertEqual(emitter.lastReauthenticateSuccess?.userId, user.uid)
		XCTAssertTrue(auth.signInCredentials.isEmpty)
	}

	func test_reportsNoUser_withoutOpeningTheSheet() {
		auth.currentUser = nil

		sut.reauthenticateWithGoogle()

		assertFailed(code: "no_user", message: "No user signed in.")
		XCTAssertEqual(googleSignIn.signInCalls, 0)
	}

	func test_reportsAClosedSheet_asCancelled() {
		googleSignIn.signInError = Fixtures.makeGoogleSignInError(.canceled, "The user canceled the sign-in flow.")

		sut.reauthenticateWithGoogle()

		assertFailed(code: "cancelled", message: "The user canceled the sign-in flow.")
	}

	func test_reportsTheGoogleAccountOfAnotherUser_asUserMismatch() {
		user.reauthenticateError = Fixtures.makeAuthError(.userMismatch, "Mismatch.")

		sut.reauthenticateWithGoogle()

		assertFailed(code: "user_mismatch", message: "Mismatch.")
	}

	func test_reportsNoUser_whenTheUserSignedOutWhileTheSheetWasOpen() throws {
		googleSignIn.holdsCompletions = true
		sut.reauthenticateWithGoogle()
		auth.currentUser = nil

		let completion = try XCTUnwrap(googleSignIn.pendingCompletions.first)
		completion("valid-token", "access-token", nil)

		assertFailed(code: "no_user", message: "No user signed in.")
		XCTAssertTrue(user.reauthenticateCredentials.isEmpty)
	}

	func test_reportsUserMismatch_whenAnotherUserSignedInWhileTheSheetWasOpen() throws {
		googleSignIn.holdsCompletions = true
		sut.reauthenticateWithGoogle()
		let otherUser = Fixtures.makeVerifiedUser(uid: "uid-other")
		auth.currentUser = otherUser

		let completion = try XCTUnwrap(googleSignIn.pendingCompletions.first)
		completion("valid-token", "access-token", nil)

		assertFailed(
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended."
		)
		XCTAssertTrue(user.reauthenticateCredentials.isEmpty)
		XCTAssertTrue(otherUser.reauthenticateCredentials.isEmpty)
	}

	func test_reportsUserMismatch_whenTheSheetFailsAfterAnotherUserSignedIn() throws {
		googleSignIn.holdsCompletions = true
		sut.reauthenticateWithGoogle()
		auth.currentUser = Fixtures.makeVerifiedUser(uid: "uid-other")

		let completion = try XCTUnwrap(googleSignIn.pendingCompletions.first)
		completion(nil, "", Fixtures.makeGoogleSignInError(.canceled, "Cancelled."))

		assertFailed(
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended."
		)
	}

	func test_reportsUserMismatch_whenAnotherUserSignedInBeforeFirebaseAnswered() {
		user.onReauthenticateCallback = { self.auth.currentUser = Fixtures.makeVerifiedUser(uid: "uid-other") }

		sut.reauthenticateWithGoogle()

		assertFailed(
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended."
		)
	}

	func test_reportsNoUser_whenTheUserSignedOutBeforeFirebaseAnswered() {
		user.onReauthenticateCallback = { self.auth.currentUser = nil }

		sut.reauthenticateWithGoogle()

		assertFailed(code: "no_user", message: "No user signed in.")
	}

	func test_reportsUserMismatch_whenRefusedAfterAnotherUserSignedIn() {
		user.onReauthenticateCallback = { self.auth.currentUser = Fixtures.makeVerifiedUser(uid: "uid-other") }
		user.reauthenticateError = Fixtures.makeAuthError(.networkError, "Offline.")

		sut.reauthenticateWithGoogle()

		assertFailed(
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended."
		)
	}

	/// What Firebase's library answers after a sign-out: it finds nobody where the user was.
	func test_reportsNoUser_whenFirebaseTakesASignOutForAMismatch() {
		user.onReauthenticateCallback = { self.auth.currentUser = nil }
		user.reauthenticateError = Fixtures.makeAuthError(.userMismatch, "Mismatch.")

		sut.reauthenticateWithGoogle()

		assertFailed(code: "no_user", message: "No user signed in.")
	}

	// -----------------------------------------------------------------------
	// MARK: Helpers
	// -----------------------------------------------------------------------

	/// Checks that the call reported one auth_error, then failed on
	/// reauthenticate_failure with the same message.
	private func assertFailed(
		code: String,
		message: String,
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		let record = AuthErrorRecord(operation: "reauthenticate_with_google", code: code, message: message)
		XCTAssertEqual(emitter.authErrors, [record], file: file, line: line)
		XCTAssertEqual(emitter.signals, ["auth_error", "reauthenticate_failure"], file: file, line: line)
		XCTAssertEqual(emitter.reauthenticateFailureErrors, [message], file: file, line: line)
	}
}
