package com.dparksports.emojiwifi

import android.content.Context
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
data class HistoryEntry(
    val wifiName: String,
    val password: String,
    val description: String,
    val source: String,
    val timestamp: Long,
    val id: String,
)

/** 50-entry history, persisted as JSON in SharedPreferences (mac parity). */
class HistoryStore(context: Context) {
    companion object {
        private const val PREFS = "emojiwifi_history"
        private const val KEY = "entries"
        private const val MAX_ENTRIES = 50
    }

    private val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private val json = Json { ignoreUnknownKeys = true }

    fun load(): List<HistoryEntry> =
        prefs.getString(KEY, null)?.let { text ->
            runCatching { json.decodeFromString<List<HistoryEntry>>(text) }.getOrDefault(emptyList())
        } ?: emptyList()

    fun save(entries: List<HistoryEntry>) {
        prefs.edit().putString(KEY, json.encodeToString(entries.take(MAX_ENTRIES))).apply()
    }

    /** Inserts at the front, caps at [MAX_ENTRIES]; returns the new list. */
    fun add(entries: List<HistoryEntry>, entry: HistoryEntry): List<HistoryEntry> =
        (listOf(entry) + entries).take(MAX_ENTRIES)
}
