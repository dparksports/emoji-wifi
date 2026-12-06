import XCTest
@testable import EmojiWifi

/// Rules hand-entered credentials must follow (core/spec.md).
final class CredentialValidatorTests: XCTestCase {
    // MARK: SSID — 32 UTF-8 bytes, non-empty

    func testSSIDByteCounting() {
        XCTAssertEqual(CredentialValidator.ssidBytes("🍕"), 4)
        XCTAssertEqual(CredentialValidator.ssidBytes("NETGEAR-5G"), 10)
        XCTAssertEqual(CredentialValidator.ssidBytes("🍕🚀🌌"), 12)
    }

    func testSSIDAtByteLimitIsValid() {
        let eightPizzas = String(repeating: "🍕", count: 8) // exactly 32 bytes
        XCTAssertTrue(CredentialValidator.isSSIDValid(eightPizzas))
    }

    func testSSIDOverByteLimitIsInvalid() {
        let ninePizzas = String(repeating: "🍕", count: 9) // 36 bytes
        XCTAssertFalse(CredentialValidator.isSSIDValid(ninePizzas))
        XCTAssertTrue(CredentialValidator.ssidMessage(ninePizzas)?.contains("36 of 32 bytes") ?? false)
    }

    func testEmptySSIDIsInvalid() {
        XCTAssertFalse(CredentialValidator.isSSIDValid(""))
        XCTAssertNotNil(CredentialValidator.ssidMessage(""))
    }

    func testValidSSIDHasNoMessage() {
        XCTAssertNil(CredentialValidator.ssidMessage("FritzBox4711_5GHz"))
    }

    // MARK: Password — non-empty, ≤ 63 characters

    func testEmptyPasswordIsInvalid() {
        XCTAssertFalse(CredentialValidator.isPasswordValid(""))
        XCTAssertNotNil(CredentialValidator.passwordMessage(""))
    }

    func testPasswordLengthBounds() {
        XCTAssertTrue(CredentialValidator.isPasswordValid(String(repeating: "a", count: 63)))
        XCTAssertFalse(CredentialValidator.isPasswordValid(String(repeating: "a", count: 64)))
        XCTAssertTrue(CredentialValidator.isPasswordValid("ab")) // short is valid, warned below
        XCTAssertNil(CredentialValidator.passwordMessage(String(repeating: "a", count: 63)))
        XCTAssertNotNil(CredentialValidator.passwordMessage(String(repeating: "a", count: 64)))
    }

    func testShortPasswordWarns() {
        XCTAssertTrue(
            CredentialValidator.passwordWarning("ab1!")?.contains("WPA2/WPA3 minimum") ?? false
        )
    }

    func testPasswordWithQREscapableCharactersWarns() {
        for char in ["\\", ";", ",", ":", "\""] {
            XCTAssertTrue(
                CredentialValidator.passwordWarning("pa\(char)ss")?.contains("escapes") ?? false,
                "expected a warning for password containing \(char)"
            )
        }
    }

    func testCleanPasswordHasNoWarning() {
        XCTAssertNil(CredentialValidator.passwordWarning("correct horse battery"))
    }

    // MARK: Generated passwords conform to the shared spec

    /// Windows parity (2026.10.24): generated passwords must never contain
    /// the WIFI: payload escape set, because some phone readers display the
    /// backslash escapes literally.
    func testGeneratedPasswordsAvoidQREscapableCharacters() {
        let escapable: Set<Character> = ["\\", ";", ",", ":", "\""]
        for length in stride(from: 8, through: 63, by: 11) {
            for _ in 0..<50 {
                let password = PasswordGenerator.generateWiFiPassword(length: length)
                XCTAssertTrue(
                    Set(password).isDisjoint(with: escapable),
                    "generated password contained a QR-escapable character: \(password)"
                )
            }
        }
    }
}
