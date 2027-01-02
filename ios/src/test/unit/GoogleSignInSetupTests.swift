//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import GoogleSignIn
import XCTest

// MARK: - GoogleSignInSetupTests

final class GoogleSignInSetupTests: XCTestCase {

	private let clientID = "123-abc.apps.googleusercontent.com"
	private let scheme = "com.googleusercontent.apps.123-abc"

	// -----------------------------------------------------------------------
	// MARK: configuration
	// -----------------------------------------------------------------------

	func test_configuration_keepsTheInfoPlistConfiguration() throws {
		let current = GIDConfiguration(clientID: clientID)

		let configuration = try GoogleSignInSetup.configuration(
			current: current,
			firebaseClientID: "456-def.apps.googleusercontent.com",
			urlSchemes: [scheme]
		).get()

		XCTAssertIdentical(configuration, current)
	}

	func test_configuration_usesTheFirebaseClientID_withoutAnInfoPlistOne() throws {
		let configuration = try GoogleSignInSetup.configuration(
			current: nil,
			firebaseClientID: clientID,
			urlSchemes: [scheme]
		).get()

		XCTAssertEqual(configuration.clientID, clientID)
	}

	func test_configuration_usesTheFirebaseClientID_whenTheInfoPlistOneIsEmpty() throws {
		let configuration = try GoogleSignInSetup.configuration(
			current: GIDConfiguration(clientID: ""),
			firebaseClientID: clientID,
			urlSchemes: [scheme]
		).get()

		XCTAssertEqual(configuration.clientID, clientID)
	}

	func test_configuration_fails_withoutAClientID() {
		for firebaseClientID in [nil, ""] as [String?] {
			let setup = GoogleSignInSetup.configuration(
				current: nil,
				firebaseClientID: firebaseClientID,
				urlSchemes: [scheme]
			)

			XCTAssertThrowsError(try setup.get()) { error in
				XCTAssertEqual(error as? GoogleSignInSetup.Problem, .noClientID)
			}
		}
	}

	func test_configuration_fails_withoutTheReversedClientIDScheme() {
		let setup = GoogleSignInSetup.configuration(
			current: nil,
			firebaseClientID: clientID,
			urlSchemes: ["mygame", clientID]
		)

		XCTAssertThrowsError(try setup.get()) { error in
			XCTAssertEqual(error as? GoogleSignInSetup.Problem, .missingURLScheme(scheme))
		}
	}

	func test_configuration_matchesTheSchemeInAnyCase() throws {
		let configuration = try GoogleSignInSetup.configuration(
			current: nil,
			firebaseClientID: clientID,
			urlSchemes: ["mygame", "COM.GoogleUserContent.Apps.123-ABC"]
		).get()

		XCTAssertEqual(configuration.clientID, clientID)
	}

	// -----------------------------------------------------------------------
	// MARK: prepare
	// -----------------------------------------------------------------------

	func test_prepare_givesGoogleSignInTheConfiguration() {
		let signIn = FakeGoogleSignIn()

		let problem = GoogleSignInSetup.prepare(signIn, firebaseClientID: clientID, urlSchemes: [scheme])

		XCTAssertNil(problem)
		XCTAssertEqual(signIn.configuration?.clientID, clientID)
	}

	func test_prepare_leavesGoogleSignInAsItWas_whenItCantStart() {
		let signIn = FakeGoogleSignIn()

		let problem = GoogleSignInSetup.prepare(signIn, firebaseClientID: clientID, urlSchemes: [])

		XCTAssertEqual(problem, .missingURLScheme(scheme))
		XCTAssertNil(signIn.configuration)
	}

	// -----------------------------------------------------------------------
	// MARK: urlSchemes
	// -----------------------------------------------------------------------

	func test_urlSchemes_listsTheSchemesOfEveryURLType() {
		let urlTypes: [[String: Any]] = [
			["CFBundleURLName": "app", "CFBundleURLSchemes": ["mygame"]],
			["CFBundleURLName": "no schemes"],
			["CFBundleURLSchemes": [scheme, "second"]]
		]

		XCTAssertEqual(
			GoogleSignInSetup.urlSchemes(inURLTypes: urlTypes),
			["mygame", scheme, "second"]
		)
	}

	func test_urlSchemes_isEmpty_withoutURLTypes() {
		XCTAssertEqual(GoogleSignInSetup.urlSchemes(inURLTypes: nil), [])
	}
}

// MARK: - FakeGoogleSignIn

private final class FakeGoogleSignIn: GoogleSignInConfigurable {
	var configuration: GIDConfiguration?
}
