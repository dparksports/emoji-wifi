package com.dparksports.emojiwifi

import java.security.SecureRandom

/**
 * Port of mac/Sources/EmojiWifi/Models.swift PasswordGenerator: length
 * clamped to 8–63, at least one character from every selected class, rest
 * from the union, shuffled.
 */
object PasswordGenerator {
    private const val LOWER_CASE = "abcdefghijklmnopqrstuvwxyz"
    private const val UPPER_CASE = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    private const val DIGITS = "0123456789"

    // No \ ; , : " — the WIFI: QR payload escapes those, and readers that
    // don't unescape display the backslash literally (core/spec.md).
    private const val SPECIAL = "!@#\$%^&*()_+-=[]{}|.<>?"

    private val rng = SecureRandom()

    fun generateWiFiPassword(
        length: Int = 62,
        includeUppercase: Boolean = true,
        includeLowercase: Boolean = true,
        includeNumbers: Boolean = true,
        includeSpecialChars: Boolean = true,
    ): String {
        val clampedLength = length.coerceIn(8, 63)
        val classes = buildList {
            if (includeLowercase) add(LOWER_CASE)
            if (includeUppercase) add(UPPER_CASE)
            if (includeNumbers) add(DIGITS)
            if (includeSpecialChars) add(SPECIAL)
        }
        if (classes.isEmpty()) return ""

        val chars = CharArray(clampedLength)
        for (i in classes.indices) chars[i] = pick(classes[i])
        val union = classes.joinToString("")
        for (i in classes.size until clampedLength) chars[i] = pick(union)
        shuffle(chars)
        return String(chars)
    }

    private fun pick(from: String): Char = from[rng.nextInt(from.length)]

    private fun shuffle(chars: CharArray) {
        for (i in chars.size - 1 downTo 1) {
            val j = rng.nextInt(i + 1)
            val tmp = chars[i]
            chars[i] = chars[j]
            chars[j] = tmp
        }
    }
}
