package com.dparksports.emojiwifi

import android.graphics.Bitmap
import android.graphics.Color
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.EncodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.common.BitMatrix
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeWriter
import java.util.concurrent.atomic.AtomicBoolean

/** QR rendering (WIFI: payload → Bitmap) for the share screen. */
object QrCodes {
    // CHARACTER_SET is load-bearing: ZXing defaults to ISO-8859-1, which
    // replaces every emoji in the SSID with '?' — and UTF-8 is what the
    // Wi-Fi Network Config format expects readers to decode.
    private val ENCODE_HINTS = mapOf(
        EncodeHintType.CHARACTER_SET to "UTF-8",
        EncodeHintType.ERROR_CORRECTION to "M",
        EncodeHintType.MARGIN to 1,
    )

    /** Pure-JVM (ZXing only) so the unit tests can round-trip it. */
    fun wifiQrMatrix(ssid: String, password: String, size: Int = 600): BitMatrix =
        QRCodeWriter().encode(
            WiFiQRPayload.build(ssid = ssid, password = password),
            BarcodeFormat.QR_CODE,
            size,
            size,
            ENCODE_HINTS,
        )

    fun wifiQrBitmap(ssid: String, password: String, size: Int = 600): Bitmap =
        matrixToBitmap(wifiQrMatrix(ssid, password, size))

    fun matrixToBitmap(matrix: BitMatrix): Bitmap {
        val pixels = IntArray(matrix.width * matrix.height)
        for (y in 0 until matrix.height) {
            val offset = y * matrix.width
            for (x in 0 until matrix.width) {
                pixels[offset + x] = if (matrix[x, y]) Color.BLACK else Color.WHITE
            }
        }
        return Bitmap.createBitmap(pixels, matrix.width, matrix.height, Bitmap.Config.ARGB_8888)
    }
}

/**
 * Decodes QR frames from the CameraX analyzer pipeline. Calls [onScanned]
 * exactly once per arm — the first frame that decodes wins; re-arm with
 * [reset] to scan again (the "Scan again" button).
 */
class QrFrameAnalyzer(private val onScanned: (String) -> Unit) {
    private val reader = MultiFormatReader().apply {
        setHints(mapOf(DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE)))
    }
    private val done = AtomicBoolean(false)

    /** Allows the analyzer to deliver a new result after a successful scan. */
    fun reset() = done.set(false)

    fun analyze(image: androidx.camera.core.ImageProxy) {
        try {
            if (done.get()) return
            val source = yPlaneLuminanceSource(image)
            val text = try {
                reader.decodeWithState(BinaryBitmap(HybridBinarizer(source))).text
            } catch (_: Exception) {
                null
            } finally {
                reader.reset()
            }
            if (text != null && done.compareAndSet(false, true)) {
                onScanned(text)
            }
        } finally {
            image.close()
        }
    }

    /**
     * Builds a luminance source from the Y plane, honoring rowStride/pixelStride
     * (CameraX frames are not tightly packed on many devices).
     */
    private fun yPlaneLuminanceSource(image: androidx.camera.core.ImageProxy): LuminanceSource {
        val plane = image.planes[0]
        val buffer = plane.buffer
        val width = image.width
        val height = image.height
        val rowStride = plane.rowStride
        val pixelStride = plane.pixelStride

        val data = ByteArray(width * height)
        if (pixelStride == 1 && rowStride == width) {
            buffer.get(data)
        } else {
            var out = 0
            for (row in 0 until height) {
                buffer.position(row * rowStride)
                if (pixelStride == 1) {
                    buffer.get(data, out, width)
                } else {
                    for (col in 0 until width) {
                        data[out + col] = buffer.get(row * rowStride + col * pixelStride)
                    }
                }
                out += width
            }
        }
        return PlanarYUVLuminanceSource(data, width, height, 0, 0, width, height, false)
    }
}
