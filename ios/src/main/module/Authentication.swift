//
// © 2026-present Firebase Team https://github.com/firebase-team
//

import FirebaseAuth
import Foundation
import GoogleSignIn
import UIKit

// MARK: - Authentication

// The Google flows live in Authentication+Google.swift, so the state and the helpers they
// share are internal rather than private.
@objc public class Authentication: NSObject {

	// -----------------------------------------------------------------------
	// MARK: Constants
	// -----------------------------------------------------------------------

	static let tag = "GodotFirebaseAuth"

	/// An auth_error's operation: the name GDScript calls the method by.
	enum Operation {
		static let createUser = "create_user"
		static let signIn = "sign_in"
		static let signInWithGoogle = "sign_in_with_google"
		static let signInAnonymously = "sign_in_anonymously"
		static let linkAnonymousWithGoogle = "link_anonymous_with_google"
		static let reauthenticateWithGoogle = "reauthenticate_with_google"
		static let signInWithPendingCredential = "sign_in_with_pending_credential"
		static let signOut = "sign_out"
		static let sendVerificationEmail = "send_verification_email"
		static let sendPasswordResetEmail = "send_password_reset_email"
		static let deleteCurrentUser = "delete_current_user"
	}

	/// The signal a failed sign-in, link or re-authentication reports on after auth_error.
	enum FailureSignal {
		case auth
		case link
		case reauthenticate
	}

	// Firebase names no provider for anonymous sign-in; is_provider_available takes this one.
	private static let anonymousProviderID = "anonymous"

	// -----------------------------------------------------------------------
	// MARK: State
	// -----------------------------------------------------------------------

	let emitter: any SignalEmitting

	/// Injected auth provider — FirebaseAuthWrapper in production,
	/// MockAuth in unit tests.
	let auth: AuthProviding

	/// Injected Google Sign-In provider — GIDSignInWrapper in production,
	/// MockGoogleSignIn in unit tests.
	let googleSignIn: GoogleSignInProviding

	/// Retained so it is available when the Google Sign-In completion fires.
	/// Strong — not weak — because in unit tests the view controller is owned
	/// only by this property; a weak reference deallocates it immediately,
	/// causing every Google sign-in path to hit the 'not initialized' guard.
	/// In production the view controller is independently owned by the window
	/// hierarchy, so there is no retain cycle in either context.
	var viewController: UIViewController?

	var pendingCredential = PendingCredential()

	// -----------------------------------------------------------------------
	// MARK: Initialisers
	// -----------------------------------------------------------------------

	/// Production initialiser — called from FirebasePlugin.mm.
	/// Uses the real Firebase Auth and Google Sign-In singletons.
	@objc public init(emitter: any SignalEmitting, viewController: UIViewController) {
		self.emitter = emitter
		self.auth = FirebaseAuthWrapper()
		self.googleSignIn = GIDSignInWrapper()
		self.viewController = viewController
	}

	/// Test-only initialiser.  `internal` visibility lets @testable imports
	/// reach it without exposing it as part of the public API.
	/// No Firebase singleton is touched.
	init(
		emitter: any SignalEmitting,
		auth: AuthProviding,
		googleSignIn: GoogleSignInProviding,
		viewController: UIViewController? = nil
	) {
		self.emitter = emitter
		self.auth = auth
		self.googleSignIn = googleSignIn
		self.viewController = viewController
	}

	// -----------------------------------------------------------------------
	// MARK: Public API — mirrors Authentication.kt; the Google flows are in Authentication+Google.swift
	// -----------------------------------------------------------------------

	// MARK: createUser

	@objc public func createUser(_ email: String, password: String) {
		auth.createUser(withEmail: email, password: password) { [weak self] _, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] User creation failed: \(error.localizedDescription)")
				self.fail(Operation.createUser, .auth, error)
				return
			}
			self.pendingCredential.drop()
			guard let godotUser = self.getCurrentUser() else {
				NSLog("[\(Self.tag)] User creation succeeded but user is nil.")
				self.fail(
					Operation.createUser,
					.auth,
					code: AuthErrorCodes.unknown,
					message: "User creation succeeded but user is null."
				)
				return
			}
			NSLog("[\(Self.tag)] User created with email: \(email)")
			self.emitter.emitAuthSuccess(godotUser)
		}
	}

	// MARK: signIn

	@objc public func signIn(_ email: String, password: String) {
		auth.signIn(withEmail: email, password: password) { [weak self] _, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Sign-in with email failed: \(error.localizedDescription)")
				self.fail(Operation.signIn, .auth, error)
				return
			}
			self.pendingCredential.drop()
			guard let godotUser = self.getCurrentUser() else {
				NSLog("[\(Self.tag)] Authentication succeeded but user is nil.")
				self.fail(
					Operation.signIn,
					.auth,
					code: AuthErrorCodes.unknown,
					message: "Authentication succeeded but user is null."
				)
				return
			}
			NSLog("[\(Self.tag)] Signed in with email: \(email)")
			self.emitter.emitAuthSuccess(godotUser)
		}
	}

	// MARK: signInAnonymously

	@objc public func signInAnonymously() {
		if let currentUser = auth.currentUser {
			NSLog(
				"[\(Self.tag)] User already signed in (uid=\(currentUser.uid), " +
					"isAnonymous=\(currentUser.isAnonymous)). Skipping anonymous sign-in."
			)
			fail(
				Operation.signInAnonymously,
				.auth,
				code: AuthErrorCodes.alreadySignedIn,
				message: "User is already signed in."
			)
			return
		}
		auth.signInAnonymously { [weak self] _, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Anonymous sign-in failed: \(error.localizedDescription)")
				self.fail(Operation.signInAnonymously, .auth, error)
				return
			}
			self.pendingCredential.drop()
			guard let godotUser = self.getCurrentUser() else {
				NSLog("[\(Self.tag)] Anonymous sign-in succeeded but user is nil.")
				self.fail(
					Operation.signInAnonymously,
					.auth,
					code: AuthErrorCodes.unknown,
					message: "Anonymous sign-in succeeded but user is null."
				)
				return
			}
			let uid = self.auth.currentUser?.uid ?? "unknown"
			NSLog("[\(Self.tag)] Signed in anonymously as \(uid)")
			self.emitter.emitAuthSuccess(godotUser)
		}
	}

	// MARK: isProviderAvailable

	// Whether this app can sign in with the provider. Email and anonymous sign-in need no setup in
	// the app; a provider turned off in the Firebase console still fails with operation_not_allowed.
	@objc public func isProviderAvailable(_ providerID: String) -> Bool {
		switch providerID {
		case GoogleAuthProvider.id:
			return viewController != nil && googleSignIn.prepareSignIn() == nil
		case EmailAuthProvider.id, Self.anonymousProviderID:
			return true
		default:
			return false
		}
	}

	// MARK: isSignedIn

	@objc public func isSignedIn() -> Bool {
		return auth.currentUser != nil
	}

	// MARK: signOut

	@objc public func signOut() {
		pendingCredential.drop()
		do {
			try auth.signOut()
			googleSignIn.signOut()
			NSLog("[\(Self.tag)] Signed out successfully.")
			emitter.emitSignOutSuccess(true)
		} catch {
			NSLog("[\(Self.tag)] Sign-out failed: \(error.localizedDescription)")
			reportError(Operation.signOut, error)
			emitter.emitSignOutSuccess(false)
			emitter.emitAuthFailure("Failed to sign out: \(error.localizedDescription)")
		}
	}

	// MARK: sendVerificationEmail

	@objc public func sendVerificationEmail() {
		guard let currentUser = auth.currentUser else {
			NSLog("[\(Self.tag)] No user signed in.")
			reportError(Operation.sendVerificationEmail, code: AuthErrorCodes.noUser, message: "No user signed in.")
			emitter.emitEmailVerificationSent(false)
			emitter.emitAuthFailure("Failed to send verification email: No user signed in.")
			return
		}
		currentUser.sendEmailVerification { [weak self] error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Failed to send verification email: \(error.localizedDescription)")
				self.reportError(Operation.sendVerificationEmail, error)
				self.emitter.emitEmailVerificationSent(false)
				self.emitter.emitAuthFailure(
					"Failed to send verification email: \(error.localizedDescription)"
				)
				return
			}
			NSLog("[\(Self.tag)] Verification email sent.")
			self.emitter.emitEmailVerificationSent(true)
		}
	}

	// MARK: sendPasswordResetEmail

	@objc public func sendPasswordResetEmail(_ email: String) {
		auth.sendPasswordReset(withEmail: email) { [weak self] error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Password reset failed: \(error.localizedDescription)")
				self.reportError(Operation.sendPasswordResetEmail, error)
				self.emitter.emitPasswordResetSent(false)
				self.emitter.emitAuthFailure(
					"Failed to send password reset email: \(error.localizedDescription)"
				)
				return
			}
			NSLog("[\(Self.tag)] Password reset email sent to \(email).")
			self.emitter.emitPasswordResetSent(true)
		}
	}

	// MARK: getCurrentUser

	@objc public func getCurrentUser() -> GodotFirebaseUser? {
		guard let user = auth.currentUser else { return nil }
		return godotUser(user)
	}

	// MARK: deleteCurrentUser

	@objc public func deleteCurrentUser() {
		guard let currentUser = auth.currentUser else {
			NSLog("[\(Self.tag)] No user signed in.")
			reportError(Operation.deleteCurrentUser, code: AuthErrorCodes.noUser, message: "No user signed in.")
			emitter.emitUserDeleted(false)
			emitter.emitAuthFailure("Delete failed: No user signed in.")
			return
		}
		currentUser.delete { [weak self] error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Failed to delete user: \(error.localizedDescription)")
				self.reportError(Operation.deleteCurrentUser, error)
				self.emitter.emitUserDeleted(false)
				self.emitter.emitAuthFailure("Delete failed: \(error.localizedDescription)")
				return
			}
			NSLog("[\(Self.tag)] User deleted.")
			self.emitter.emitUserDeleted(true)
		}
	}
}

// MARK: - Private helpers

extension Authentication {

	func godotUser(_ user: AuthUserProviding) -> GodotFirebaseUser {
		let godotUser = GodotFirebaseUser(
			userId: user.uid,
			name: user.displayName,
			email: user.email,
			photoUrl: user.photoURL?.absoluteString,
			isEmailVerified: user.isEmailVerified,
			isAnonymous: user.isAnonymous
		)
		// The SDK lists the providers in no fixed order; sorted, they match on every launch and on Android.
		godotUser.providerIds = user.providerIDs.sorted()
		return godotUser
	}

	// auth_error goes out before a call's own failure signals, so a game that listens to both
	// has the code by the time the older signals arrive.
	private func reportError(_ operation: String, code: String, message: String) {
		emitter.emitAuthError(operation, code: code, message: message)
	}

	private func reportError(_ operation: String, _ error: Error) {
		reportError(operation, code: AuthErrorCodes.of(error), message: error.localizedDescription)
	}

	// Reports the failure on auth_error, then on the call's failure signal with the same message.
	func fail(_ operation: String, _ signal: FailureSignal, code: String, message: String) {
		reportError(operation, code: code, message: message)
		switch signal {
		case .auth:
			emitter.emitAuthFailure(message)
		case .link:
			emitter.emitLinkFailure(message)
		case .reauthenticate:
			emitter.emitReauthenticateFailure(message)
		}
	}

	func fail(_ operation: String, _ signal: FailureSignal, _ error: Error) {
		fail(operation, signal, code: AuthErrorCodes.of(error), message: error.localizedDescription)
	}
}
