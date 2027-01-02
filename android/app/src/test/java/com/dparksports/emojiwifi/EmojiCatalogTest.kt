package com.dparksports.emojiwifi

import kotlin.io.path.readText
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Validates the shared catalog (catalog/EmojiCatalog.json + combos.csv) and
 * the Android copy in app/src/main/assets/, plus the generator behavior.
 * Mirrors mac/Tests/EmojiWifiTests/EmojiCatalogTests.swift.
 */
class EmojiCatalogTest {
    private val catalogJson = WiFiQRPayloadVectorsTest.repoRoot()
        .resolve("catalog/EmojiCatalog.json").readText()
    private val combosCsv = WiFiQRPayloadVectorsTest.repoRoot()
        .resolve("catalog/combos.csv").readText()
    private val generator = EmojiGenerator.fromJson(catalogJson, combosCsv)

    @Test
    fun catalogLoadedWithFullPool() {
        assertTrue("catalog shrank: ${generator.catalog.size}", generator.catalog.size >= 1300)
        assertEquals(generator.catalog.size, generator.singleEmojis.size)
        assertEquals("catalog emojis must be unique", generator.catalog.size, generator.catalog.map { it.emoji }.toSet().size)
        assertTrue(generator.categories.size >= 8)
        assertTrue(generator.catalog.all { it.emoji.isNotEmpty() && it.name.isNotEmpty() })
    }

    @Test
    fun syncedAssetCopiesMatchCanonical() {
        val root = WiFiQRPayloadVectorsTest.repoRoot()
        val assets = root.resolve("android/app/src/main/assets")
        assertEquals(
            "android asset EmojiCatalog.json drifted — run python3 -I catalog/tools/sync_catalog.py",
            root.resolve("catalog/EmojiCatalog.json").readText(),
            assets.resolve("EmojiCatalog.json").readText(),
        )
        assertEquals(
            "android asset combos.csv drifted — run python3 -I catalog/tools/sync_catalog.py",
            root.resolve("catalog/combos.csv").readText(),
            assets.resolve("combos.csv").readText(),
        )
    }

    @Test
    fun everyEmojiFitsThe32ByteSsidBudgetOnItsOwn() {
        for (entry in generator.catalog) {
            assertTrue(
                "${entry.emoji} is ${entry.emoji.toByteArray(Charsets.UTF_8).size} bytes",
                entry.emoji.toByteArray(Charsets.UTF_8).size <= EmojiGenerator.SSID_MAX_BYTES,
            )
        }
    }

    @Test
    fun curatedCombosParse() {
        assertTrue("combos shrank: ${generator.curatedCombos.size}", generator.curatedCombos.size >= 70)
        assertTrue(generator.curatedCombos.all { it.name.isNotEmpty() && it.emojis.isNotEmpty() })
    }

    @Test
    fun descriptionComesFromCatalog() {
        assertEquals("Pizza", generator.description("🍕"))
        assertFalse(generator.description("📶").isEmpty())
    }

    @Test
    fun findUsedEmojisDetectsEmojisInsidePastNames() {
        val used = generator.findUsedEmojis(listOf("🍕🍕🍕", "🚀 Café", "plain text network"))
        assertTrue("🍕" in used)
        assertTrue("🚀" in used)
        assertFalse("🎉" in used)
        assertTrue(generator.findUsedEmojis(emptyList()).isEmpty())
    }

    @Test
    fun randomSingleEmojiExcludesUsedEmojis() {
        val excluded = generator.singleEmojis.take(20).toSet()
        repeat(50) {
            assertFalse(excluded.contains(generator.randomSingleEmoji(excluding = excluded)))
        }
    }

    @Test
    fun randomSingleEmojiFallsBackWhenEverythingExcluded() {
        val everything = generator.singleEmojis.toSet()
        assertFalse(generator.randomSingleEmoji(excluding = everything).isEmpty())
    }

    @Test
    fun generatedNamesStayWithin32ByteSsidLimit() {
        repeat(100) {
            val name = generator.generateRandomLengthName()
            assertTrue(
                "name is ${name.toByteArray(Charsets.UTF_8).size} bytes",
                name.toByteArray(Charsets.UTF_8).size <= EmojiGenerator.SSID_MAX_BYTES,
            )
        }
    }

    @Test
    fun themedCombinationsAreDeterministicAndFresh() {
        val first = EmojiGenerator.fromJson(catalogJson, combosCsv).themedCombos
        val second = EmojiGenerator.fromJson(catalogJson, combosCsv).themedCombos
        assertTrue("six themed combos per category", first.size >= 40)
        assertEquals("themed combos must be identical across runs", first.size, second.size)
        assertTrue(
            "themed combos must be identical across runs",
            first.zip(second).all { it.first == it.second },
        )

        val curated = generator.curatedCombos.map { it.emojis }.toSet()
        assertTrue("themed combos must not duplicate curated ones", first.all { it.emojis !in curated })
        assertTrue(first.all { it.emojis.toByteArray(Charsets.UTF_8).size <= EmojiGenerator.SSID_MAX_BYTES })
    }

    @Test
    fun getAllCombinationsIncludesCuratedAndThemed() {
        assertTrue(generator.allCombos.size >= generator.curatedCombos.size + 40)
    }
}
