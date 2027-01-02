//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

@testable import firebase_plugin
import Foundation
import UIKit
import XCTest

// MARK: - ProviderAvailabilityTests

/// is_provider_available: whether this app can sign in with a provider, by the
/// provider's Firebase id.
final class ProviderAvailabilityTests: XCTestCase {

	private var googleSignIn: MockGoogleSignIn!

	override func setUp() {
		super.setUp()
		googleSignIn = MockGoogleSignIn()
	}

	override func tearDown() {
		googleSignIn = nil
		super.tearDown()
	}

	func test_google_isAvailable_whenGoogleSignInIsReady() {
		XCTAssertTrue(makeAuthentication().isProviderAvailable("google.com"))
	}

	func test_google_isUnavailable_whenGoogleSignInIsNotConfigured() {
		googleSignIn.prepareProblem = "No client id."

		XCTAssertFalse(makeAuthentication().isProviderAvailable("google.com"))
	}

	func test_google_isUnavailable_withoutAViewController() {
		XCTAssertFalse(makeAuthentication(viewController: nil).isProviderAvailable("google.com"))
	}

	func test_answersByProviderID() {
		let sut = makeAuthentication()

		XCTAssertTrue(sut.isProviderAvailable("password"))
		XCTAssertTrue(sut.isProviderAvailable("anonymous"))
		XCTAssertFalse(sut.isProviderAvailable("apple.com"))
		XCTAssertFalse(sut.isProviderAvailable("phone"))
		XCTAssertFalse(sut.isProviderAvailable(""))
	}

	private func makeAuthentication(viewController: UIViewController? = UIViewController()) -> Authentication {
		Fixtures.makeAuthentication(googleSignIn: googleSignIn, viewController: viewController)
	}
}
