package com.dparksports.emojiwifi

import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.HybridBinarizer
import kotlin.io.path.readText
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Round-trips the rendered QR matrix back through a ZXing decode. Guards the
 * UTF-8 encode hint: without it ZXing defaults to ISO-8859-1 and every emoji
 * in the SSID becomes a literal '?' on the phone that scans the code.
 */
class QrCodesTest {
    private fun decode(ssid: String, password: String): String {
        val matrix = QrCodes.wifiQrMatrix(ssid, password)
        val pixels = IntArray(matrix.width * matrix.height)
        for (y in 0 until matrix.height) {
            for (x in 0 until matrix.width) {
                pixels[y * matrix.width + x] = if (matrix[x, y]) 0x000000 else 0xFFFFFF
            }
        }
        val source = RGBLuminanceSource(matrix.width, matrix.height, pixels)
        val reader = MultiFormatReader().apply {
            setHints(mapOf(DecodeHintType.POSSIBLE_FORMATS to listOf(com.google.zxing.BarcodeFormat.QR_CODE)))
        }
        return reader.decode(BinaryBitmap(HybridBinarizer(source))).text
    }

    @Test
    fun emojiSSIDSurvivesTheQR() {
        val decoded = decode("🍕🎉🚀", "correct horse battery")
        assertEquals(WiFiQRPayload.build(ssid = "🍕🎉🚀", password = "correct horse battery"), decoded)
        assertEquals("🍕🎉🚀", WiFiQRPayload.parse(decoded).first)
    }

    @Test
    fun themedCombinationFromTheCatalogSurvivesTheQR() {
        val combos = EmojiGenerator.fromJson(
            WiFiQRPayloadVectorsTest.repoRoot().resolve("catalog/EmojiCatalog.json").readText(),
            WiFiQRPayloadVectorsTest.repoRoot().resolve("catalog/combos.csv").readText(),
        )
        val combo = combos.allCombos.first { it.emojis.toByteArray(Charsets.UTF_8).size >= 8 }
        val decoded = decode(combo.emojis, "Z2jv+?.x\$8RnCE|eQOhA")
        assertEquals(combo.emojis, WiFiQRPayload.parse(decoded).first)
    }

    @Test
    fun asciiSSIDStillRoundTrips() {
        val decoded = decode("NETGEAR-5G", "abcdef12")
        assertEquals("NETGEAR-5G", WiFiQRPayload.parse(decoded).first)
        assertEquals("abcdef12", WiFiQRPayload.parse(decoded).second)
    }

    @Test
    fun matrixIsSquareWithQuietZone() {
        val matrix = QrCodes.wifiQrMatrix("home", "abcdef12", size = 600)
        assertEquals(600, matrix.width)
        assertEquals(600, matrix.height)
        // Quiet zone: nothing rendered on the outermost ring.
        var hasInk = false
        for (i in 0 until matrix.width) {
            hasInk = hasInk || matrix[i, 0] || matrix[0, i] || matrix[i, matrix.height - 1]
        }
        assertTrue("QR must keep its quiet zone", !hasInk)
    }
}
