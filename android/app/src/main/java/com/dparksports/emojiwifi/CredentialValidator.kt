package com.dparksports.emojiwifi

/**
 * Rules shared with the other platform apps via core/spec.md: SSIDs are
 * limited to 32 octets (UTF-8 bytes — an emoji costs ~4); WPA passwords are
 * 8–63 characters; passwords containing the QR escape set (\ ; , : ") are
 * allowed by hand-entry but flagged, since some phone readers display the
 * payload's backslash escapes literally.
 */
object CredentialValidator {
    const val MAX_SSID_BYTES = 32
    const val MAX_PASSWORD_LENGTH = 63
    val QR_ESCAPABLE_CHARACTERS = setOf('\\', ';', ',', ':', '"')

    fun ssidBytes(ssid: String): Int = ssid.toByteArray(Charsets.UTF_8).size

    fun isSSIDValid(ssid: String): Boolean =
        ssid.isNotEmpty() && ssidBytes(ssid) <= MAX_SSID_BYTES

    /** Blocking problem for an SSID, or null when it can be saved. */
    fun ssidMessage(ssid: String): String? {
        if (ssid.isEmpty()) return "WiFi name can't be empty."
        val bytes = ssidBytes(ssid)
        if (bytes > MAX_SSID_BYTES) {
            return "Too long: $bytes of $MAX_SSID_BYTES bytes. Routers drop SSIDs over 32 bytes — remove some characters (each emoji is ~4 bytes)."
        }
        return null
    }

    fun isPasswordValid(password: String): Boolean =
        password.isNotEmpty() && password.length <= MAX_PASSWORD_LENGTH

    /** Blocking problem for a hand-entered password, or null when it can be saved. */
    fun passwordMessage(password: String): String? {
        if (password.isEmpty()) return "Password can't be empty."
        if (password.length > MAX_PASSWORD_LENGTH) {
            return "Too long: WPA passwords are at most $MAX_PASSWORD_LENGTH characters."
        }
        return null
    }

    /** Non-blocking caution for a hand-entered password, or null. */
    fun passwordWarning(password: String): String? {
        if (password.any { it in QR_ESCAPABLE_CHARACTERS }) {
            return "Contains \\ ; , : \" — the QR payload escapes these, but some phone readers display the escapes literally."
        }
        if (password.length < 8) {
            return "Shorter than 8 characters is below the WPA2/WPA3 minimum; most routers will reject it."
        }
        return null
    }
}
