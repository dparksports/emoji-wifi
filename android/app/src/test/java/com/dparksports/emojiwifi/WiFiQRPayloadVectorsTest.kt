package com.dparksports.emojiwifi

import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths
import kotlin.io.path.readText
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Runs the shared monorepo vectors (core/vectors/wifi-payload.json) against
 * the Android implementation, keeping it behavior-identical to the mac and
 * Windows implementations. See core/spec.md.
 *
 * Run from within the monorepo checkout — the test walks up from the module
 * directory until it finds core/vectors/.
 */
class WiFiQRPayloadVectorsTest {
    @Serializable
    private data class BuildCase(
        val name: String,
        val ssid: String,
        val password: String,
        val authType: String,
        val hidden: Boolean,
        val payload: String,
    )

    @Serializable
    private data class ParseCase(
        val name: String,
        val payload: String,
        val ssid: String?,
        val password: String?,
    )

    @Serializable
    private data class Vectors(
        val build: List<BuildCase>,
        val parse: List<ParseCase>,
    )

    private fun loadVectors(): Vectors {
        val text = repoRoot().resolve("core/vectors/wifi-payload.json").readText()
        return Json.decodeFromString<Vectors>(text)
    }

    @Test
    fun buildCases() {
        val vectors = loadVectors()
        assertEquals("expected the full shared vector set", 5, vectors.build.size)
        for (case in vectors.build) {
            val payload = WiFiQRPayload.build(
                ssid = case.ssid,
                password = case.password,
                authType = case.authType,
                hidden = case.hidden,
            )
            assertEquals("build case: ${case.name}", case.payload, payload)
        }
    }

    @Test
    fun parseCases() {
        val vectors = loadVectors()
        assertEquals("expected the full shared vector set", 6, vectors.parse.size)
        for (case in vectors.parse) {
            val parsed = WiFiQRPayload.parse(case.payload)
            assertEquals("parse case: ${case.name}", case.ssid, parsed.first)
            assertEquals("parse case: ${case.name}", case.password, parsed.second)
        }
    }

    companion object {
        /**
         * Walks up from the working directory (the module dir under Gradle)
         * to the monorepo root, identified by core/vectors.
         */
        fun repoRoot(): Path {
            var dir: Path? = Paths.get(System.getProperty("user.dir")).toAbsolutePath()
            repeat(8) {
                val candidate = dir ?: return@repeat
                if (Files.exists(candidate.resolve("core/vectors/wifi-payload.json"))) {
                    return candidate
                }
                dir = candidate.parent
            }
            throw IllegalStateException(
                "core/vectors/wifi-payload.json not found above " +
                    System.getProperty("user.dir") +
                    " — run the tests from within the emoji-wifi monorepo checkout",
            )
        }
    }
}
