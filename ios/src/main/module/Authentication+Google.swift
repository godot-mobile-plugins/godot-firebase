//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

import FirebaseAuth
import Foundation
import UIKit

// MARK: - Google sign-in

extension Authentication {

	// MARK: signInWithGoogle

	@objc public func signInWithGoogle() {
		pendingCredential.drop()
		requestGoogleTokens(Operation.signInWithGoogle, .auth) { [weak self] idToken, accessToken in
			let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
			self?.signInWithCredential(Operation.signInWithGoogle, credential)
		}
	}

	// MARK: linkAnonymousWithGoogle

	@objc public func linkAnonymousWithGoogle() {
		let generation = pendingCredential.drop()
		guard let currentUser = auth.currentUser else {
			NSLog("[\(Self.tag)] No user signed in.")
			fail(
				Operation.linkAnonymousWithGoogle,
				.link,
				code: AuthErrorCodes.noUser,
				message: "No user signed in."
			)
			return
		}
		guard currentUser.isAnonymous else {
			NSLog("[\(Self.tag)] Current user is not anonymous (uid=\(currentUser.uid)). Cannot link.")
			fail(
				Operation.linkAnonymousWithGoogle,
				.link,
				code: AuthErrorCodes.notAnonymous,
				message: "Current user is not anonymous."
			)
			return
		}
		let uid = currentUser.uid
		NSLog("[\(Self.tag)] Linking anonymous user (uid=\(uid)) with Google.")
		requestGoogleTokens(Operation.linkAnonymousWithGoogle, .link) { [weak self] idToken, accessToken in
			self?.linkWithGoogle(idToken: idToken, accessToken: accessToken, uid: uid, generation: generation)
		}
	}

	// MARK: reauthenticateWithGoogle

	@objc public func reauthenticateWithGoogle() {
		pendingCredential.drop()
		guard let uid = auth.currentUser?.uid else {
			NSLog("[\(Self.tag)] No user signed in.")
			fail(
				Operation.reauthenticateWithGoogle,
				.reauthenticate,
				code: AuthErrorCodes.noUser,
				message: "No user signed in."
			)
			return
		}
		NSLog("[\(Self.tag)] Re-authenticating with Google.")
		requestGoogleTokens(Operation.reauthenticateWithGoogle, .reauthenticate) { [weak self] idToken, accessToken in
			self?.reauthenticate(idToken: idToken, accessToken: accessToken, uid: uid)
		}
	}

	// MARK: hasPendingCredential

	@objc public func hasPendingCredential() -> Bool {
		return pendingCredential.isKept(for: auth.currentUser?.uid)
	}

	// MARK: signInWithPendingCredential

	@objc public func signInWithPendingCredential() {
		guard let credential = pendingCredential.take(for: auth.currentUser?.uid) else {
			NSLog("[\(Self.tag)] No pending credential.")
			fail(
				Operation.signInWithPendingCredential,
				.auth,
				code: AuthErrorCodes.noPendingCredential,
				message: "No pending credential."
			)
			return
		}
		NSLog("[\(Self.tag)] Signing in with the pending credential.")
		signInWithCredential(Operation.signInWithPendingCredential, credential)
	}
}

// MARK: - Google sign-in helpers

extension Authentication {

	// The credential comes from Google: the sheet's, or the one a refused link kept.
	private func signInWithCredential(_ operation: String, _ credential: AuthCredential) {
		auth.signIn(with: credential) { [weak self] result, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] signInWithCredential:failure: \(error.localizedDescription)")
				self.fail(operation, .auth, error)
				return
			}
			guard let godotUser = self.getCurrentUser() else {
				NSLog("[\(Self.tag)] Authentication with Google succeeded but user is nil.")
				self.fail(
					operation,
					.auth,
					code: AuthErrorCodes.unknown,
					message: "Authentication with Google succeeded but user is null."
				)
				return
			}
			let uid = result?.user.uid ?? "unknown"
			NSLog("[\(Self.tag)] signInWithCredential:success -> \(uid)")
			self.emitter.emitAuthSuccess(godotUser)
		}
	}

	// The user with this uid, who asked for a Google flow, if they are still signed in. Checked again
	// after Google's sheet and after Firebase's answer, because the game can sign out or sign another
	// user in during both. Reports the failure and returns nil then: the chosen Google account and
	// Firebase's answer must reach only the user who asked.
	private func userWhoAsked(_ uid: String, _ operation: String, _ signal: FailureSignal) -> AuthUserProviding? {
		guard let currentUser = auth.currentUser else {
			NSLog("[\(Self.tag)] The user signed out before the Google flow ended.")
			fail(operation, signal, code: AuthErrorCodes.noUser, message: "No user signed in.")
			return nil
		}
		guard currentUser.uid == uid else {
			NSLog("[\(Self.tag)] Another user signed in before the Google flow ended.")
			fail(
				operation,
				signal,
				code: AuthErrorCodes.userMismatch,
				message: "The signed-in user changed before the call ended."
			)
			return nil
		}
		return currentUser
	}

	private func reauthenticate(idToken: String, accessToken: String, uid: String) {
		guard let currentUser = userWhoAsked(uid, Operation.reauthenticateWithGoogle, .reauthenticate) else {
			return
		}
		let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
		currentUser.reauthenticate(with: credential) { [weak self] _, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] reauthenticate:failure: \(error.localizedDescription)")
				// A Google account other than the user's own fails here as user_mismatch. So does a sign-out
				// before Firebase's answer, because its library compares with whoever is signed in by then.
				if self.userWhoAsked(uid, Operation.reauthenticateWithGoogle, .reauthenticate) == nil {
					return
				}
				self.fail(Operation.reauthenticateWithGoogle, .reauthenticate, error)
				return
			}
			guard let user = self.userWhoAsked(uid, Operation.reauthenticateWithGoogle, .reauthenticate) else {
				return
			}
			NSLog("[\(Self.tag)] reauthenticate:success")
			self.emitter.emitReauthenticateSuccess(self.godotUser(user))
		}
	}

	private func linkWithGoogle(idToken: String, accessToken: String, uid: String, generation: Int) {
		guard let currentUser = userWhoAsked(uid, Operation.linkAnonymousWithGoogle, .link) else { return }
		guard currentUser.isAnonymous else {
			NSLog("[\(Self.tag)] The user is no longer anonymous during linkWithGoogle.")
			fail(
				Operation.linkAnonymousWithGoogle,
				.link,
				code: AuthErrorCodes.notAnonymous,
				message: "Current user is not anonymous."
			)
			return
		}
		let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
		currentUser.link(with: credential) { [weak self] _, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] linkWithCredential:failure: \(error.localizedDescription)")
				// When Firebase's library signed the user out because of this failure, the failure says why
				// nobody is signed in.
				let signedOutByFirebase = self.auth.currentUser == nil && AuthErrorCodes.signsUserOut(error)
				if !signedOutByFirebase, self.userWhoAsked(uid, Operation.linkAnonymousWithGoogle, .link) == nil {
					return
				}
				// Kept before the failure goes out, so a game that hears it can already ask for it.
				if AuthErrorCodes.of(error) == AuthErrorCodes.credentialAlreadyInUse {
					let updated = (error as NSError).userInfo[AuthErrors.userInfoUpdatedCredentialKey]
					let refused = updated as? AuthCredential ?? credential
					self.pendingCredential.keep(refused, generation: generation, uid: uid)
				}
				self.fail(Operation.linkAnonymousWithGoogle, .link, error)
				return
			}
			guard let user = self.userWhoAsked(uid, Operation.linkAnonymousWithGoogle, .link) else { return }
			NSLog("[\(Self.tag)] linkWithCredential:success -> \(uid)")
			self.emitter.emitLinkSuccess(self.godotUser(user))
		}
	}

	// Each request carries its own operation, failure signal and continuation, so
	// the plugin can't mix them up. Google Sign-In itself remembers only the newest
	// request: an earlier one that hasn't ended never answers, and the account
	// chosen for it can go to the newer one. That's why the README asks for one at
	// a time.
	private func requestGoogleTokens(
		_ operation: String,
		_ signal: FailureSignal,
		onTokens: @escaping (_ idToken: String, _ accessToken: String) -> Void
	) {
		guard let viewController else {
			NSLog("[\(Self.tag)] ViewController not set.")
			fail(
				operation,
				signal,
				code: AuthErrorCodes.notConfigured,
				message: "Google Sign-In not initialized."
			)
			return
		}
		if let problem = googleSignIn.prepareSignIn() {
			NSLog("[\(Self.tag)] Google Sign-In not configured. \(problem)")
			fail(
				operation,
				signal,
				code: AuthErrorCodes.notConfigured,
				message: "Google Sign-In not initialized."
			)
			return
		}
		googleSignIn.signIn(withPresenting: viewController) { [weak self] idToken, accessToken, error in
			guard let self else { return }
			if let error {
				NSLog("[\(Self.tag)] Google sign-in failed: \(error.localizedDescription)")
				self.fail(operation, signal, error)
				return
			}
			guard let idToken else {
				NSLog("[\(Self.tag)] Google sign-in: missing ID token.")
				self.fail(
					operation,
					signal,
					code: AuthErrorCodes.unknown,
					message: "Google Sign-In: missing ID token."
				)
				return
			}
			onTokens(idToken, accessToken)
		}
	}
}

// MARK: - Pending credential

extension Authentication {

	/// The Google credential of a link that failed with credential_already_in_use, which
	/// sign_in_with_pending_credential signs in with. Each sign-out and each new Google flow drops it
	/// and starts a new generation, so a link answered late can't bring back what they dropped.
	/// Another user can sign in without dropping it, e.g. with an email address, and must not end up in
	/// that Google account. So it is kept with the uid of the user who asked for the link.
	/// The Godot calls and the Firebase and Google Sign-In answers all come on the main thread, so
	/// it needs no lock.
	struct PendingCredential {
		private var credential: AuthCredential?
		private var uid: String?
		private var generation = 0

		// With nobody signed in it is kept too: a game can delete the anonymous user before it switches.
		func isKept(for currentUid: String?) -> Bool {
			return credential != nil && (currentUid == nil || currentUid == uid)
		}

		@discardableResult
		mutating func drop() -> Int {
			credential = nil
			generation += 1
			return generation
		}

		mutating func keep(_ credential: AuthCredential, generation: Int, uid: String) {
			if generation == self.generation {
				self.credential = credential
				self.uid = uid
			}
		}

		mutating func take(for currentUid: String?) -> AuthCredential? {
			guard isKept(for: currentUid) else { return nil }
			let taken = credential
			credential = nil
			return taken
		}
	}
}
