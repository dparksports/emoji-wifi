package com.dparksports.emojiwifi

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Port of mac/Tests/EmojiWifiTests/PasswordGeneratorTests.swift and
 * CredentialValidatorTests.swift.
 */
class PasswordAndCredentialTest {
    // MARK: PasswordGenerator

    @Test
    fun lengthIsClampedTo8And63() {
        assertEquals(8, PasswordGenerator.generateWiFiPassword(length = 3).length)
        assertEquals(63, PasswordGenerator.generateWiFiPassword(length = 100).length)
        assertEquals(20, PasswordGenerator.generateWiFiPassword(length = 20).length)
    }

    @Test
    fun returnsEmptyWhenNoCharacterClassSelected() {
        assertEquals(
            "",
            PasswordGenerator.generateWiFiPassword(
                length = 20,
                includeUppercase = false,
                includeLowercase = false,
                includeNumbers = false,
                includeSpecialChars = false,
            ),
        )
    }

    @Test
    fun guaranteesAtLeastOneCharacterPerSelectedClass() {
        repeat(20) {
            val password = PasswordGenerator.generateWiFiPassword(length = 8)
            assertTrue(password.any { it.isLowerCase() })
            assertTrue(password.any { it.isUpperCase() })
            assertTrue(password.any { it.isDigit() })
            assertTrue(password.any { it in "!@#\$%^&*()_+-=[]{}|.<>?" })
        }
    }

    @Test
    fun usesOnlySelectedClasses() {
        val password = PasswordGenerator.generateWiFiPassword(
            length = 30,
            includeUppercase = false,
            includeLowercase = true,
            includeNumbers = false,
            includeSpecialChars = false,
        )
        assertEquals(30, password.length)
        assertTrue(password.all { it in 'a'..'z' })
    }

    @Test
    fun specialsOnlyPasswordUsesSpecialCharset() {
        val charset = "!@#\$%^&*()_+-=[]{}|.<>?"
        val password = PasswordGenerator.generateWiFiPassword(
            length = 40,
            includeUppercase = false,
            includeLowercase = false,
            includeNumbers = false,
            includeSpecialChars = true,
        )
        assertTrue(password.all { it in charset })
    }

    // MARK: CredentialValidator — SSID

    @Test
    fun ssidByteCounting() {
        assertEquals(4, CredentialValidator.ssidBytes("🍕"))
        assertEquals(10, CredentialValidator.ssidBytes("NETGEAR-5G"))
        assertEquals(12, CredentialValidator.ssidBytes("🍕🚀🌌"))
    }

    @Test
    fun ssidAtByteLimitIsValid() {
        val eightPizzas = "🍕".repeat(8) // exactly 32 bytes
        assertTrue(CredentialValidator.isSSIDValid(eightPizzas))
    }

    @Test
    fun ssidOverByteLimitIsInvalid() {
        val ninePizzas = "🍕".repeat(9) // 36 bytes
        assertFalse(CredentialValidator.isSSIDValid(ninePizzas))
        assertTrue(CredentialValidator.ssidMessage(ninePizzas)?.contains("36 of 32 bytes") == true)
    }

    @Test
    fun emptySSIDIsInvalid() {
        assertFalse(CredentialValidator.isSSIDValid(""))
        assertNotNull(CredentialValidator.ssidMessage(""))
    }

    @Test
    fun validSSIDHasNoMessage() {
        assertNull(CredentialValidator.ssidMessage("FritzBox4711_5GHz"))
    }

    // MARK: CredentialValidator — password

    @Test
    fun emptyPasswordIsInvalid() {
        assertFalse(CredentialValidator.isPasswordValid(""))
        assertNotNull(CredentialValidator.passwordMessage(""))
    }

    @Test
    fun passwordLengthBounds() {
        assertTrue(CredentialValidator.isPasswordValid("a".repeat(63)))
        assertFalse(CredentialValidator.isPasswordValid("a".repeat(64)))
        assertTrue(CredentialValidator.isPasswordValid("ab")) // short is valid, warned below
        assertNull(CredentialValidator.passwordMessage("a".repeat(63)))
        assertNotNull(CredentialValidator.passwordMessage("a".repeat(64)))
    }

    @Test
    fun shortPasswordWarns() {
        assertTrue(
            CredentialValidator.passwordWarning("ab1!")?.contains("WPA2/WPA3 minimum") == true,
        )
    }

    @Test
    fun passwordWithQREscapableCharactersWarns() {
        for (char in listOf("\\", ";", ",", ":", "\"")) {
            assertTrue(
                "expected a warning for password containing $char",
                CredentialValidator.passwordWarning("pa${char}ss")?.contains("escapes") == true,
            )
        }
    }

    @Test
    fun cleanPasswordHasNoWarning() {
        assertNull(CredentialValidator.passwordWarning("correct horse battery"))
    }

    // MARK: Generated passwords conform to the shared spec

    /**
     * Windows parity (2026.10.24): generated passwords must never contain
     * the WIFI: payload escape set, because some phone readers display the
     * backslash escapes literally.
     */
    @Test
    fun generatedPasswordsAvoidQREscapableCharacters() {
        val escapable = setOf('\\', ';', ',', ':', '"')
        for (length in 8..63 step 11) {
            repeat(50) {
                val password = PasswordGenerator.generateWiFiPassword(length = length)
                assertTrue(
                    "generated password contained a QR-escapable character: $password",
                    password.none { it in escapable },
                )
            }
        }
    }
}
