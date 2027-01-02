//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import FirebaseAuth
import Foundation
import GoogleSignIn
import UIKit
import XCTest

// MARK: - AuthErrorTests

/// auth_error: every failure reports its operation, a stable code and the
/// native message before the call's own failure signals.
final class AuthErrorTests: XCTestCase {

	/// The failure signal that follows auth_error.
	private enum FailureSignal: String {
		case auth = "auth_failure"
		case link = "link_with_google_failure"
	}

	private var emitter: MockAuthenticationEmitter!
	private var auth: MockAuth!
	private var googleSignIn: MockGoogleSignIn!
	private var sut: Authentication!

	override func setUp() {
		super.setUp()
		emitter = MockAuthenticationEmitter()
		auth = MockAuth()
		googleSignIn = MockGoogleSignIn()
		sut = Fixtures.makeAuthentication(
			emitter: emitter,
			auth: auth,
			googleSignIn: googleSignIn
		)
	}

	override func tearDown() {
		sut = nil
		googleSignIn = nil
		auth = nil
		emitter = nil
		super.tearDown()
	}

	// -----------------------------------------------------------------------
	// MARK: Sign-in and account creation
	// -----------------------------------------------------------------------

	func test_signIn_reportsTheCode_beforeAuthFailure() {
		auth.signInError = Fixtures.makeAuthError(.wrongPassword, "The password is invalid.")

		sut.signIn("user@example.com", password: "wrong")

		assertFailed("sign_in", code: "wrong_password", message: "The password is invalid.", on: .auth)
	}

	func test_createUser_reportsTheCode_beforeAuthFailure() {
		auth.createUserError = Fixtures.makeAuthError(.emailAlreadyInUse, "The email is taken.")

		sut.createUser("taken@example.com", password: "password123")

		assertFailed("create_user", code: "email_already_in_use", message: "The email is taken.", on: .auth)
	}

	func test_signIn_reportsUnknown_whenUserIsNilAfterSuccess() {
		auth.currentUser = nil

		sut.signIn("user@example.com", password: "secret")

		assertFailed(
			"sign_in",
			code: "unknown",
			message: "Authentication succeeded but user is null.",
			on: .auth
		)
	}

	func test_signInAnonymously_reportsAlreadySignedIn() {
		auth.currentUser = Fixtures.makeVerifiedUser()

		sut.signInAnonymously()

		assertFailed(
			"sign_in_anonymously",
			code: "already_signed_in",
			message: "User is already signed in.",
			on: .auth
		)
	}

	func test_signInAnonymously_reportsTheCode_beforeAuthFailure() {
		auth.signInAnonymouslyError = Fixtures.makeAuthError(.networkError, "Network error.")

		sut.signInAnonymously()

		assertFailed("sign_in_anonymously", code: "network", message: "Network error.", on: .auth)
	}

	// -----------------------------------------------------------------------
	// MARK: signInWithGoogle
	// -----------------------------------------------------------------------

	func test_signInWithGoogle_reportsCancelled_whenTheUserClosesTheSheet() {
		googleSignIn.signInError = Fixtures.makeGoogleSignInError(.canceled, "The user canceled the sign-in flow.")

		sut.signInWithGoogle()

		assertFailed(
			"sign_in_with_google",
			code: "cancelled",
			message: "The user canceled the sign-in flow.",
			on: .auth
		)
	}

	func test_signInWithGoogle_reportsNotConfigured_withoutAClientID() {
		googleSignIn.prepareProblem = "No client id."

		sut.signInWithGoogle()

		assertFailed(
			"sign_in_with_google",
			code: "not_configured",
			message: "Google Sign-In not initialized.",
			on: .auth
		)
	}

	func test_signInWithGoogle_reportsUnknown_whenTheIDTokenIsMissing() {
		googleSignIn.idToken = nil

		sut.signInWithGoogle()

		assertFailed(
			"sign_in_with_google",
			code: "unknown",
			message: "Google Sign-In: missing ID token.",
			on: .auth
		)
	}

	func test_signInWithGoogle_reportsTheCode_whenFirebaseRefusesTheCredential() {
		auth.signInWithCredentialError = Fixtures.makeAuthError(.userDisabled, "The account is disabled.")

		sut.signInWithGoogle()

		assertFailed("sign_in_with_google", code: "user_disabled", message: "The account is disabled.", on: .auth)
	}

	// -----------------------------------------------------------------------
	// MARK: linkAnonymousWithGoogle
	// -----------------------------------------------------------------------

	func test_linkAnonymousWithGoogle_reportsNoUser() {
		auth.currentUser = nil

		sut.linkAnonymousWithGoogle()

		assertFailed("link_anonymous_with_google", code: "no_user", message: "No user signed in.", on: .link)
		XCTAssertEqual(googleSignIn.signInCalls, 0)
	}

	func test_linkAnonymousWithGoogle_reportsNotAnonymous() {
		auth.currentUser = Fixtures.makeVerifiedUser()

		sut.linkAnonymousWithGoogle()

		assertFailed(
			"link_anonymous_with_google",
			code: "not_anonymous",
			message: "Current user is not anonymous.",
			on: .link
		)
		XCTAssertEqual(googleSignIn.signInCalls, 0)
	}

	func test_linkAnonymousWithGoogle_reportsNotConfigured_withoutAViewController() {
		auth.currentUser = Fixtures.makeAnonymousUser()
		let noViewControllerSut = Fixtures.makeAuthentication(
			emitter: emitter,
			auth: auth,
			googleSignIn: googleSignIn,
			viewController: nil
		)

		noViewControllerSut.linkAnonymousWithGoogle()

		assertFailed(
			"link_anonymous_with_google",
			code: "not_configured",
			message: "Google Sign-In not initialized.",
			on: .link
		)
	}

	func test_linkAnonymousWithGoogle_reportsCancelled_asTheLink() {
		auth.currentUser = Fixtures.makeAnonymousUser()
		googleSignIn.signInError = Fixtures.makeGoogleSignInError(.canceled, "Cancelled.")

		sut.linkAnonymousWithGoogle()

		assertFailed("link_anonymous_with_google", code: "cancelled", message: "Cancelled.", on: .link)
	}

	func test_linkAnonymousWithGoogle_reportsTheCode_whenFirebaseRefusesTheLink() {
		let anonUser = Fixtures.makeAnonymousUser()
		anonUser.linkError = Fixtures.makeAuthError(.credentialAlreadyInUse, "The credential is in use.")
		auth.currentUser = anonUser

		sut.linkAnonymousWithGoogle()

		assertFailed(
			"link_anonymous_with_google",
			code: "credential_already_in_use",
			message: "The credential is in use.",
			on: .link
		)
	}

	func test_linkAnonymousWithGoogle_reportsNotAnonymous_whenTheUserSignsInDuringThePicker() {
		let anonUser = Fixtures.makeAnonymousUser()
		auth.currentUser = anonUser
		googleSignIn.holdsCompletions = true
		sut.linkAnonymousWithGoogle()
		auth.currentUser = Fixtures.makeVerifiedUser(uid: anonUser.uid)

		googleSignIn.pendingCompletions[0]("valid-token", "access-token", nil)

		assertFailed(
			"link_anonymous_with_google",
			code: "not_anonymous",
			message: "Current user is not anonymous.",
			on: .link
		)
	}

	func test_linkAnonymousWithGoogle_reportsNoUser_whenTheUserSignsOutDuringThePicker() {
		googleSignIn.holdsCompletions = true
		let cancelled = Fixtures.makeGoogleSignInError(.canceled, "Cancelled.")
		for (idToken, error) in [("valid-token", nil), (nil, cancelled), (nil, nil)] as [(String?, Error?)] {
			emitter.reset()
			auth.currentUser = Fixtures.makeAnonymousUser()
			sut.linkAnonymousWithGoogle()
			auth.currentUser = nil

			googleSignIn.pendingCompletions.last?(idToken, "access-token", error)

			assertFailed("link_anonymous_with_google", code: "no_user", message: "No user signed in.", on: .link)
		}
	}

	func test_eachGoogleRequest_reportsItsOwnOperation() {
		auth.currentUser = Fixtures.makeAnonymousUser()
		googleSignIn.holdsCompletions = true
		sut.signInWithGoogle()
		sut.linkAnonymousWithGoogle()
		let cancelled = Fixtures.makeGoogleSignInError(.canceled, "Cancelled.")

		googleSignIn.pendingCompletions[1](nil, "", cancelled)
		googleSignIn.pendingCompletions[0](nil, "", cancelled)

		XCTAssertEqual(emitter.authErrors, [
			AuthErrorRecord(operation: "link_anonymous_with_google", code: "cancelled", message: "Cancelled."),
			AuthErrorRecord(operation: "sign_in_with_google", code: "cancelled", message: "Cancelled.")
		])
		XCTAssertEqual(emitter.signals, ["auth_error", "link_with_google_failure", "auth_error", "auth_failure"])
	}

	// -----------------------------------------------------------------------
	// MARK: Account calls with their own result signals
	// -----------------------------------------------------------------------

	func test_signOut_reportsTheFailure_beforeItsOwnSignals() {
		auth.signOutError = Fixtures.makeAuthError(.keychainError, "Keychain error.")

		sut.signOut()

		assertReported(
			"sign_out",
			code: "unknown",
			message: "Keychain error.",
			then: ["sign_out_success", "auth_failure"]
		)
		XCTAssertEqual(emitter.signOutSuccessValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Failed to sign out: Keychain error."])
	}

	func test_sendVerificationEmail_reportsTheRawMessage_beforeItsOwnSignals() {
		let user = Fixtures.makeUnverifiedUser()
		user.sendEmailVerificationError = Fixtures.makeAuthError(.userTokenExpired, "Expired.")
		auth.currentUser = user

		sut.sendVerificationEmail()

		assertReported(
			"send_verification_email",
			code: "user_token_expired",
			message: "Expired.",
			then: ["email_verification_sent", "auth_failure"]
		)
		XCTAssertEqual(emitter.emailVerificationSentValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Failed to send verification email: Expired."])
	}

	func test_sendPasswordResetEmail_reportsTheRawMessage_beforeItsOwnSignals() {
		auth.sendPasswordResetError = Fixtures.makeAuthError(.invalidEmail, "Badly formatted.")

		sut.sendPasswordResetEmail("bad")

		assertReported(
			"send_password_reset_email",
			code: "invalid_email",
			message: "Badly formatted.",
			then: ["password_reset_sent", "auth_failure"]
		)
		XCTAssertEqual(emitter.passwordResetSentValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Failed to send password reset email: Badly formatted."])
	}

	func test_deleteCurrentUser_reportsTheRawMessage_beforeItsOwnSignals() {
		let user = Fixtures.makeVerifiedUser()
		user.deleteError = Fixtures.makeAuthError(.requiresRecentLogin, "Sign in again.")
		auth.currentUser = user

		sut.deleteCurrentUser()

		assertReported(
			"delete_current_user",
			code: "requires_recent_login",
			message: "Sign in again.",
			then: ["user_deleted", "auth_failure"]
		)
		XCTAssertEqual(emitter.userDeletedValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Delete failed: Sign in again."])
	}

	// -----------------------------------------------------------------------
	// MARK: Success
	// -----------------------------------------------------------------------

	func test_staysSilent_whenCallsSucceed() {
		auth.currentUser = Fixtures.makeVerifiedUser()

		sut.signIn("user@example.com", password: "secret")
		sut.signInWithGoogle()
		sut.sendVerificationEmail()
		sut.sendPasswordResetEmail("user@example.com")
		sut.deleteCurrentUser()
		sut.signOut()

		XCTAssertTrue(emitter.authErrors.isEmpty)
		XCTAssertEqual(emitter.signals, [
			"auth_success",
			"auth_success",
			"email_verification_sent",
			"password_reset_sent",
			"user_deleted",
			"sign_out_success"
		])
	}

	// -----------------------------------------------------------------------
	// MARK: Helpers
	// -----------------------------------------------------------------------

	/// Checks that the call reported one auth_error and then the given signals, in order.
	private func assertReported(
		_ operation: String,
		code: String,
		message: String,
		then signals: [String],
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		let record = AuthErrorRecord(operation: operation, code: code, message: message)
		XCTAssertEqual(emitter.authErrors, [record], file: file, line: line)
		XCTAssertEqual(emitter.signals, ["auth_error"] + signals, file: file, line: line)
	}

	/// Checks that a sign-in or link reported one auth_error, then failed on its
	/// failure signal with the same message.
	private func assertFailed(
		_ operation: String,
		code: String,
		message: String,
		on signal: FailureSignal,
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		assertReported(operation, code: code, message: message, then: [signal.rawValue], file: file, line: line)
		let failures = signal == .auth ? emitter.authFailureErrors : emitter.linkFailureErrors
		XCTAssertEqual(failures, [message], file: file, line: line)
	}
}

// MARK: - Another user, or none, before a link ends

extension AuthErrorTests {

	func test_linkAnonymousWithGoogle_reportsUserMismatch_whenAnotherAnonymousUserSignsInDuringThePicker() {
		assertLinksNobody(onceSignedInAs: Fixtures.makeAnonymousUser(uid: "uid-anon-other"))
	}

	func test_linkAnonymousWithGoogle_reportsUserMismatch_whenAnotherAccountSignsInDuringThePicker() {
		assertLinksNobody(onceSignedInAs: Fixtures.makeVerifiedUser())
	}

	/// Checks that a link reports user_mismatch and links neither user when
	/// `otherUser` signs in while the sheet is open.
	private func assertLinksNobody(
		onceSignedInAs otherUser: MockAuthUser,
		file: StaticString = #filePath,
		line: UInt = #line
	) {
		let anonUser = Fixtures.makeAnonymousUser()
		auth.currentUser = anonUser
		googleSignIn.holdsCompletions = true
		sut.linkAnonymousWithGoogle()
		auth.currentUser = otherUser

		googleSignIn.pendingCompletions[0]("valid-token", "access-token", nil)

		assertFailed(
			"link_anonymous_with_google",
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended.",
			on: .link,
			file: file,
			line: line
		)
		XCTAssertTrue(anonUser.linkCredentials.isEmpty, file: file, line: line)
		XCTAssertTrue(otherUser.linkCredentials.isEmpty, file: file, line: line)
	}

	func test_linkAnonymousWithGoogle_reportsUserMismatch_whenAnotherUserSignsInBeforeFirebaseAnswers() {
		linkAnonymousUser(changingTheUserTo: Fixtures.makeVerifiedUser())

		assertFailed(
			"link_anonymous_with_google",
			code: "user_mismatch",
			message: "The signed-in user changed before the call ended.",
			on: .link
		)
	}

	func test_linkAnonymousWithGoogle_reportsNoUser_whenTheUserSignsOutBeforeFirebaseAnswers() {
		linkAnonymousUser(changingTheUserTo: nil)

		assertFailed("link_anonymous_with_google", code: "no_user", message: "No user signed in.", on: .link)
	}

	/// Links an anonymous user.  Before Firebase answers that the link succeeded,
	/// `otherUser` signs in or, when it is nil, the anonymous user signs out.
	private func linkAnonymousUser(changingTheUserTo otherUser: MockAuthUser?) {
		let anonUser = Fixtures.makeAnonymousUser()
		auth.currentUser = anonUser
		anonUser.onLinkCallback = { self.auth.currentUser = otherUser }

		sut.linkAnonymousWithGoogle()
	}
}

// MARK: - Account calls without a user

extension AuthErrorTests {

	func test_sendVerificationEmail_reportsNoUser_beforeItsOwnSignals() {
		auth.currentUser = nil

		sut.sendVerificationEmail()

		assertReported(
			"send_verification_email",
			code: "no_user",
			message: "No user signed in.",
			then: ["email_verification_sent", "auth_failure"]
		)
		XCTAssertEqual(emitter.emailVerificationSentValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Failed to send verification email: No user signed in."])
	}

	func test_deleteCurrentUser_reportsNoUser_beforeItsOwnSignals() {
		auth.currentUser = nil

		sut.deleteCurrentUser()

		assertReported(
			"delete_current_user",
			code: "no_user",
			message: "No user signed in.",
			then: ["user_deleted", "auth_failure"]
		)
		XCTAssertEqual(emitter.userDeletedValues, [false])
		XCTAssertEqual(emitter.authFailureErrors, ["Delete failed: No user signed in."])
	}
}
