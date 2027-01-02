package com.dparksports.emojiwifi

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Port of mac/Tests/EmojiWifiTests/WiFiQRPayloadTests.swift. */
class WiFiQRPayloadTest {
    @Test
    fun buildEscapesSpecialCharacters() {
        assertEquals(
            "WIFI:T:WPA;S:a\\;b\\:c;P:p\\\\d\\,e\\\"f;H:false;",
            WiFiQRPayload.build(ssid = "a;b:c", password = "p\\d,e\"f"),
        )
    }

    @Test
    fun parseRoundTripsSpecialCharacters() {
        val ssid = "net;work:\"name\""
        val password = "pa\\ss;wo:rd,123!"

        val parsed = WiFiQRPayload.parse(WiFiQRPayload.build(ssid = ssid, password = password))

        assertEquals(ssid, parsed.first)
        assertEquals(password, parsed.second)
    }

    @Test
    fun parseRoundTripsEmojiSsid() {
        val parsed = WiFiQRPayload.parse(
            WiFiQRPayload.build(ssid = "🍕🎉🚀", password = "correct horse battery"),
        )

        assertEquals("🍕🎉🚀", parsed.first)
        assertEquals("correct horse battery", parsed.second)
    }

    @Test
    fun parseReadsPasswordContainingColonAndComma() {
        // Regression: these characters are in the generated password charset
        // and previously broke the naive semicolon split.
        val parsed = WiFiQRPayload.parse("WIFI:T:WPA;S:home;P:ab:cd,ef;;")

        assertEquals("home", parsed.first)
        assertEquals("ab:cd,ef", parsed.second)
    }

    @Test
    fun parseReturnsNullsForNonWifiPayload() {
        val parsed = WiFiQRPayload.parse("https://example.com")

        assertNull(parsed.first)
        assertNull(parsed.second)
    }

    @Test
    fun parseIgnoresUnknownFieldsAndKeepsValues() {
        val parsed = WiFiQRPayload.parse("WIFI:T:WPA;S:cafe;P:secret;H:true;X:extra;")

        assertEquals("cafe", parsed.first)
        assertEquals("secret", parsed.second)
    }

    @Test
    fun buildWithHiddenAndAuthType() {
        val payload = WiFiQRPayload.build(ssid = "net", password = "pw", authType = "WEP", hidden = true)
        assertEquals("WIFI:T:WEP;S:net;P:pw;H:true;", payload)
        val parsed = WiFiQRPayload.parse(payload)
        assertEquals("net", parsed.first)
        assertEquals("pw", parsed.second)
    }

    @Test
    fun trailingLoneBackslashIsKeptVerbatim() {
        val parsed = WiFiQRPayload.parse("WIFI:S:abc\\")
        assertEquals("abc\\", parsed.first)
        assertNull(parsed.second)
    }
}
