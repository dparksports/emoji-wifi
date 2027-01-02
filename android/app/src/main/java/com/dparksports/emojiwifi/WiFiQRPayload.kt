package com.dparksports.emojiwifi

/**
 * Builds and parses the "WIFI:" QR-code payload per the Wi-Fi Network Config
 * format (https://github.com/zxing/zxing/wiki/Wi-Fi-Network-Config-Format).
 * Inside the SSID and password the characters \ ; , : " must be
 * backslash-escaped, and fields are separated by unescaped semicolons —
 * otherwise phones mis-parse the password.
 *
 * Kotlin port of mac/Sources/EmojiWifi/WiFiQRPayload.swift; proven against
 * the shared vectors in core/vectors/wifi-payload.json (see core/spec.md).
 */
object WiFiQRPayload {

    fun build(
        ssid: String,
        password: String,
        authType: String = "WPA",
        hidden: Boolean = false,
    ): String {
        val hiddenFlag = if (hidden) "true" else "false"
        return "WIFI:T:$authType;S:${escape(ssid)};P:${escape(password)};H:$hiddenFlag;"
    }

    /** Returns (ssid, password); either is null when absent in the payload. */
    fun parse(payload: String): Pair<String?, String?> {
        if (!payload.startsWith("WIFI:")) {
            return null to null
        }

        var ssid: String? = null
        var password: String? = null

        for (field in splitFields(payload.substring(5))) {
            // Fields look like "K:value" with a single-letter key.
            if (field.length < 2 || field[1] != ':') continue

            val key = field[0]
            val value = unescape(field.substring(2))
            when (key) {
                'S' -> ssid = value
                'P' -> password = value
            }
        }

        return ssid to password
    }

    fun escape(value: String): String {
        val escaped = StringBuilder(value.length)
        for (c in value) {
            if (c == '\\' || c == ';' || c == ',' || c == ':' || c == '"') {
                escaped.append('\\')
            }
            escaped.append(c)
        }
        return escaped.toString()
    }

    /** Splits on *unescaped* semicolons, keeping the escape backslashes. */
    private fun splitFields(body: String): List<String> {
        val fields = mutableListOf<String>()
        val field = StringBuilder()
        var isEscaped = false

        for (c in body) {
            when {
                isEscaped -> {
                    field.append(c)
                    isEscaped = false
                }
                c == '\\' -> {
                    field.append(c)
                    isEscaped = true
                }
                c == ';' -> {
                    fields.add(field.toString())
                    field.setLength(0)
                }
                else -> field.append(c)
            }
        }

        fields.add(field.toString())
        return fields
    }

    private fun unescape(value: String): String {
        val unescaped = StringBuilder(value.length)
        var isEscaped = false

        for (c in value) {
            when {
                isEscaped -> {
                    unescaped.append(c)
                    isEscaped = false
                }
                c == '\\' -> isEscaped = true
                else -> unescaped.append(c)
            }
        }

        if (isEscaped) {
            // Trailing lone backslash — keep it verbatim.
            unescaped.append('\\')
        }

        return unescaped.toString()
    }
}
