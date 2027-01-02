package com.dparksports.emojiwifi

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlin.random.Random

/** One entry of catalog/EmojiCatalog.json (canonical, synced per app). */
@Serializable
data class CatalogEntry(
    @SerialName("Emoji") val emoji: String,
    @SerialName("Name") val name: String,
    @SerialName("Category") val category: String,
    @SerialName("SubCategory") val subCategory: String,
)

data class EmojiCombo(val name: String, val emojis: String)

/** Minimal quoted-CSV parsing, ported from mac/Sources/EmojiWifi/EmojiGenerator.swift. */
object EmojiCsv {
    fun parseLine(line: String): List<String> {
        val components = mutableListOf<String>()
        val current = StringBuilder()
        var inQuotes = false
        var i = 0
        while (i < line.length) {
            val c = line[i]
            if (c == '"' && i + 1 < line.length && line[i + 1] == '"') {
                current.append('"')
                i++
            } else if (c == '"') {
                inQuotes = !inQuotes
            } else if (c == ',' && !inQuotes) {
                components.add(current.toString())
                current.setLength(0)
            } else {
                current.append(c)
            }
            i++
        }
        components.add(current.toString())
        return components
    }

    fun parseCombos(csv: String): List<EmojiCombo> =
        csv.lineSequence()
            .drop(1)
            .filter { it.isNotBlank() }
            .mapNotNull { line ->
                val parts = parseLine(line)
                if (parts.size >= 2) EmojiCombo(parts[0].trim(), parts[1].trim()) else null
            }
            .toList()

    fun parseCatalog(json: String): List<CatalogEntry> =
        Json.decodeFromString(json)
}

/** SplitMix64 — deterministic themed combinations, ported from the mac app. */
class SplitMix64(seed: ULong) {
    private var state: ULong = seed + 0x9E3779B97F4A7C15UL

    fun next(): ULong {
        state += 0x9E3779B97F4A7C15UL
        var z = state
        z = (z xor (z shr 30)) * 0xBF58476D1CE4E5B9UL
        z = (z xor (z shr 27)) * 0x94D049BB133111EBUL
        return z xor (z shr 31)
    }
}

/**
 * Emoji WiFi name generation over the shared catalog — port of
 * EmojiWiFiGenerator in mac/Sources/EmojiWifi/EmojiGenerator.swift.
 * Pure Kotlin (no Android framework types) so the JVM test suite can drive
 * it against the canonical catalog.
 */
class EmojiGenerator(
    val catalog: List<CatalogEntry>,
    val curatedCombos: List<EmojiCombo>,
) {
    companion object {
        /** 802.11 SSIDs are limited to 32 bytes. */
        const val SSID_MAX_BYTES = 32

        private const val THEMED_COMBOS_PER_CATEGORY = 6

        // Same seed as the mac/Windows apps: themed combos stay stable
        // across launches so screenshots and docs don't shift.
        private const val COMBO_SEED = 0x20261019UL

        fun fromJson(catalogJson: String, combosCsv: String): EmojiGenerator =
            EmojiGenerator(EmojiCsv.parseCatalog(catalogJson), EmojiCsv.parseCombos(combosCsv))
    }

    val categories: List<String> = catalog.map { it.category }.distinct()

    // Declared before themedCombos: property initializers run in declaration
    // order, and generateThemedCombinations() reads this map.
    private val index: Map<String, CatalogEntry> = catalog.associateBy { it.emoji }

    val themedCombos: List<EmojiCombo> = generateThemedCombinations()
    val allCombos: List<EmojiCombo> = curatedCombos + themedCombos

    val singleEmojis: List<String> get() = catalog.map { it.emoji }

    fun randomCombo(): EmojiCombo = allCombos.random()

    fun randomSingleEmoji(excluding: Set<String> = emptySet()): String {
        val pool = singleEmojis
        val candidates = if (excluding.isEmpty()) pool else pool.filter { it !in excluding }
        return (candidates.ifEmpty { pool }).random()
    }

    fun generateSingleEmojiName(excluding: Set<String> = emptySet()): String =
        randomSingleEmoji(excluding)

    fun generateRandomLengthName(min: Int = 1, max: Int = 4, excluding: Set<String> = emptySet()): String {
        val length = Random.nextInt(min, max + 1)
        var result = ""
        repeat(length) {
            val next = randomSingleEmoji(excluding)
            if ((result + next).toByteArray(Charsets.UTF_8).size > SSID_MAX_BYTES) return result
            result += next
        }
        return result
    }

    fun description(forEmoji: String): String {
        val info = index[forEmoji] ?: return "A unique emoji symbol"
        return info.name.replaceFirstChar { it.uppercase() }
    }

    /** Returns the pool emojis appearing anywhere in the given network names. */
    fun findUsedEmojis(networkNames: List<String>): Set<String> {
        val used = mutableSetOf<String>()
        val pool = singleEmojis
        if (pool.isEmpty()) return used
        for (name in networkNames) {
            if (name.isEmpty()) continue
            for (emoji in pool) {
                if (emoji !in used && name.contains(emoji)) used.add(emoji)
            }
        }
        return used
    }

    /**
     * Auto-generates themed pairs/triples from each catalog category with a
     * seeded RNG so the list is identical on every launch (mac parity).
     */
    private fun generateThemedCombinations(): List<EmojiCombo> {
        if (catalog.isEmpty()) return emptyList()
        val rng = SplitMix64(COMBO_SEED)
        val existing = curatedCombos.map { it.emojis }.toMutableSet()
        val themed = mutableListOf<EmojiCombo>()

        for (category in categories) {
            val pool = catalog.filter { it.category == category }.map { it.emoji }
            if (pool.size < 2) continue

            var made = 0
            var attempts = 0
            while (made < THEMED_COMBOS_PER_CATEGORY && attempts < 100) {
                attempts++
                val count = 2 + (rng.next() % 2UL).toInt()
                val picked = pickDistinct(pool, count, rng)
                val emojis = picked.joinToString("")
                if (emojis.toByteArray(Charsets.UTF_8).size > SSID_MAX_BYTES || emojis in existing) continue
                existing.add(emojis)
                val name = picked.joinToString(" + ") { titleCase(index[it]?.name ?: "emoji") }
                themed.add(EmojiCombo(name, emojis))
                made++
            }
        }
        return themed
    }

    private fun pickDistinct(pool: List<String>, count: Int, rng: SplitMix64): List<String> {
        val available = pool.toMutableList()
        val picked = mutableListOf<String>()
        while (picked.size < count && available.isNotEmpty()) {
            val i = (rng.next() % available.size.toULong()).toInt()
            picked.add(available.removeAt(i))
        }
        return picked
    }

    private fun titleCase(name: String): String =
        name.split(" ").joinToString(" ") { word ->
            word.lowercase().replaceFirstChar { it.uppercase() }
        }
}
