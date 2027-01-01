//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

import FirebaseAuth
import Foundation
import GoogleSignIn

// MARK: - AuthErrorCodes

/// The codes that auth_error reports, the same on Android and iOS, and the
/// native failures they stand for.  Any other failure reports `unknown`; its
/// message keeps the native text.
enum AuthErrorCodes {
	/// The user closed Google's sign-in sheet.
	static let cancelled = "cancelled"

	/// Android only: the device has no account to sign in with.
	static let noCredential = "no_credential"

	/// Android only: the device can't show the account picker.
	static let unavailable = "unavailable"

	/// Google Sign-In lacks its client id or URL scheme, or a view controller
	/// to present its sheet on.
	static let notConfigured = "not_configured"

	static let network = "network"
	static let tooManyRequests = "too_many_requests"
	static let credentialAlreadyInUse = "credential_already_in_use"
	static let emailAlreadyInUse = "email_already_in_use"
	static let accountExistsWithDifferentCredential = "account_exists_with_different_credential"
	static let requiresRecentLogin = "requires_recent_login"
	static let userMismatch = "user_mismatch"

	/// The sign-in provider, or creating or deleting accounts, is turned off in
	/// the Firebase console.
	static let operationNotAllowed = "operation_not_allowed"

	static let invalidCredential = "invalid_credential"
	static let invalidEmail = "invalid_email"
	static let wrongPassword = "wrong_password"
	static let weakPassword = "weak_password"
	static let userDisabled = "user_disabled"
	static let userNotFound = "user_not_found"
	static let userTokenExpired = "user_token_expired"

	// Found by the plugin itself, not reported by Firebase.
	static let noUser = "no_user"
	static let notAnonymous = "not_anonymous"
	static let alreadySignedIn = "already_signed_in"
	static let noPendingCredential = "no_pending_credential"

	static let unknown = "unknown"

	// Listed one by one, so a code Firebase adds later reports unknown until it
	// is added here.
	private static let firebaseAuthCodes: [Int: String] = [
		AuthErrorCode.networkError.rawValue: network,
		AuthErrorCode.tooManyRequests.rawValue: tooManyRequests,
		AuthErrorCode.quotaExceeded.rawValue: tooManyRequests,
		AuthErrorCode.credentialAlreadyInUse.rawValue: credentialAlreadyInUse,
		AuthErrorCode.emailAlreadyInUse.rawValue: emailAlreadyInUse,
		AuthErrorCode.accountExistsWithDifferentCredential.rawValue: accountExistsWithDifferentCredential,
		AuthErrorCode.requiresRecentLogin.rawValue: requiresRecentLogin,
		AuthErrorCode.userMismatch.rawValue: userMismatch,
		AuthErrorCode.operationNotAllowed.rawValue: operationNotAllowed,
		AuthErrorCode.adminRestrictedOperation.rawValue: operationNotAllowed,
		AuthErrorCode.invalidCredential.rawValue: invalidCredential,
		AuthErrorCode.invalidEmail.rawValue: invalidEmail,
		AuthErrorCode.missingEmail.rawValue: invalidEmail,
		AuthErrorCode.wrongPassword.rawValue: wrongPassword,
		AuthErrorCode.weakPassword.rawValue: weakPassword,
		AuthErrorCode.userDisabled.rawValue: userDisabled,
		AuthErrorCode.userNotFound.rawValue: userNotFound,
		AuthErrorCode.userTokenExpired.rawValue: userTokenExpired
	]

	// Firebase's library signs the user out before it reports that their link
	// failed with one of these.  invalidUserToken reports unknown.
	private static let signingOut: Set<Int> = [
		AuthErrorCode.userDisabled.rawValue,
		AuthErrorCode.userNotFound.rawValue,
		AuthErrorCode.userTokenExpired.rawValue,
		AuthErrorCode.invalidUserToken.rawValue
	]

	/// The code for a failure that Google Sign-In or Firebase reported.  Both
	/// deliver NSErrors, so the domain and code decide.
	static func of(_ error: Error) -> String {
		let nsError = error as NSError
		if nsError.domain == AuthErrors.domain {
			return firebaseAuthCodes[nsError.code] ?? unknown
		}
		if nsError.domain == GIDSignInError.errorDomain, nsError.code == GIDSignInError.Code.canceled.rawValue {
			return cancelled
		}
		return unknown
	}

	/// Whether Firebase's library signs the user out itself when their link
	/// fails with this error.
	static func signsUserOut(_ error: Error) -> Bool {
		let nsError = error as NSError
		return nsError.domain == AuthErrors.domain && signingOut.contains(nsError.code)
	}
}
