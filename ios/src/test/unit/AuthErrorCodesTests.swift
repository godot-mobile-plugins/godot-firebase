//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import FirebaseAuth
import Foundation
import GoogleSignIn
import XCTest

// MARK: - AuthErrorCodesTests

final class AuthErrorCodesTests: XCTestCase {

	// -----------------------------------------------------------------------
	// MARK: Firebase Auth
	// -----------------------------------------------------------------------

	func test_of_mapsEachListedFirebaseAuthCode() {
		let expected: [(AuthErrorCode, String)] = [
			(.networkError, "network"),
			(.tooManyRequests, "too_many_requests"),
			(.quotaExceeded, "too_many_requests"),
			(.credentialAlreadyInUse, "credential_already_in_use"),
			(.emailAlreadyInUse, "email_already_in_use"),
			(.accountExistsWithDifferentCredential, "account_exists_with_different_credential"),
			(.requiresRecentLogin, "requires_recent_login"),
			(.userMismatch, "user_mismatch"),
			(.operationNotAllowed, "operation_not_allowed"),
			(.adminRestrictedOperation, "operation_not_allowed"),
			(.invalidCredential, "invalid_credential"),
			(.invalidEmail, "invalid_email"),
			(.missingEmail, "invalid_email"),
			(.wrongPassword, "wrong_password"),
			(.weakPassword, "weak_password"),
			(.userDisabled, "user_disabled"),
			(.userNotFound, "user_not_found"),
			(.userTokenExpired, "user_token_expired")
		]

		for (code, name) in expected {
			XCTAssertEqual(AuthErrorCodes.of(Fixtures.makeAuthError(code)), name, "code \(code.rawValue)")
		}
	}

	func test_of_reportsUnknown_forAnyOtherFirebaseAuthCode() {
		for code in [AuthErrorCode.providerAlreadyLinked, .internalError, .keychainError] {
			XCTAssertEqual(AuthErrorCodes.of(Fixtures.makeAuthError(code)), "unknown", "code \(code.rawValue)")
		}
	}

	// -----------------------------------------------------------------------
	// MARK: Google Sign-In
	// -----------------------------------------------------------------------

	func test_of_reportsCancelled_whenTheUserClosesGoogleSheet() {
		XCTAssertEqual(AuthErrorCodes.of(Fixtures.makeGoogleSignInError(.canceled)), "cancelled")
	}

	func test_of_reportsUnknown_forAnyOtherGoogleSignInFailure() {
		for code in [GIDSignInError.Code.unknown, .keychain, .hasNoAuthInKeychain] {
			XCTAssertEqual(
				AuthErrorCodes.of(Fixtures.makeGoogleSignInError(code)),
				"unknown",
				"code \(code.rawValue)"
			)
		}
	}

	// -----------------------------------------------------------------------
	// MARK: Other failures
	// -----------------------------------------------------------------------

	func test_of_readsTheDomain_beforeTheCode() {
		let cancelCode = NSError(domain: "com.test.other", code: GIDSignInError.Code.canceled.rawValue, userInfo: nil)
		let networkCode = NSError(domain: "com.test.other", code: AuthErrorCode.networkError.rawValue, userInfo: nil)

		XCTAssertEqual(AuthErrorCodes.of(cancelCode), "unknown")
		XCTAssertEqual(AuthErrorCodes.of(networkCode), "unknown")
	}
}
