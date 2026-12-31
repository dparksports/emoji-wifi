import SwiftUI

// MARK: - Emoji Picker View
/// Full-catalog picker: browse by category, search by name, see which emojis
/// you've already used (dimmed), and tap out a custom name — kept within the
/// 32-byte SSID limit — then use it as your WiFi name.
struct EmojiPickerView: View {
    let usedEmojis: Set<String>
    let onUse: (String) -> Void

    @State private var draftName = ""
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var hideUsed = false
    @State private var hoveredEmojiID: String?

    private var categories: [String] {
        ["All"] + EmojiWiFiGenerator.catalogCategories
    }

    private var filteredEntries: [EmojiCatalogEntry] {
        var entries = EmojiWiFiGenerator.catalog
        if selectedCategory != "All" {
            entries = entries.filter { $0.category == selectedCategory }
        }
        if hideUsed {
            entries = entries.filter { !usedEmojis.contains($0.emoji) }
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            entries = entries.filter { $0.name.lowercased().contains(query) }
        }
        return entries
    }

    private var draftBytes: Int { draftName.utf8.count }
    private var maxBytes: Int { EmojiWiFiGenerator.ssidMaxBytes }
    private var isAtLimit: Bool { draftBytes >= maxBytes }

    var body: some View {
        VStack(spacing: 0) {
            draftBar
            Divider()
            filterBar
            Divider()
            catalogContent
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        .searchable(text: $searchText, placement: .toolbar, prompt: "Search emojis (e.g. pizza)")
    }

    // MARK: - Draft SSID Bar
    private var draftBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(draftName.isEmpty ? "Tap emojis below to compose a WiFi name…" : draftName)
                        .font(draftName.isEmpty ? .body : .system(size: 22))
                        .foregroundStyle(draftName.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer()
                    Text("\(draftBytes)/\(maxBytes) bytes")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(isAtLimit ? .red : .secondary)
                }
                ProgressView(value: Double(min(draftBytes, maxBytes)), total: Double(maxBytes))
                    .tint(isAtLimit ? .red : .accentColor)
                    .controlSize(.small)
            }

            HStack(spacing: 8) {
                Button(action: backspace) {
                    Image(systemName: "delete.left")
                }
                .buttonStyle(.bordered)
                .disabled(draftName.isEmpty)
                .help("Remove last emoji")
                .accessibilityLabel("Remove last emoji")

                Button("Clear") { draftName = "" }
                    .buttonStyle(.bordered)
                    .disabled(draftName.isEmpty)

                Button("Use as WiFi Name") { onUse(draftName) }
                    .buttonStyle(.borderedProminent)
                    .disabled(draftName.isEmpty)
                    .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.regularMaterial)
    }

    // MARK: - Filter Bar
    private var filterBar: some View {
        HStack(spacing: 16) {
            Picker("Category", selection: $selectedCategory) {
                ForEach(categories, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: 220)

            Toggle("Hide used", isOn: $hideUsed)
                .help("Hide emojis that already appear in one of your past network names")

            Spacer()

            Text("\(filteredEntries.count) emojis")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    // MARK: - Catalog Grid / Empty States
    @ViewBuilder
    private var catalogContent: some View {
        if EmojiWiFiGenerator.catalog.isEmpty {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 36))
                    .foregroundStyle(.orange)
                Text("Emoji Catalog Unavailable")
                    .font(.headline)
                Text("EmojiCatalog.json could not be loaded from the app bundle.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredEntries.isEmpty {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("No Matching Emojis")
                    .font(.headline)
                Text("Try a different search term or clear your category filter.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if !searchText.isEmpty || selectedCategory != "All" || hideUsed {
                    Button("Reset Filters") {
                        searchText = ""
                        selectedCategory = "All"
                        hideUsed = false
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 44, maximum: 52), spacing: 6)],
                    spacing: 6
                ) {
                    ForEach(filteredEntries) { entry in
                        let isUsed = usedEmojis.contains(entry.emoji)
                        let isHovered = hoveredEmojiID == entry.id
                        Button(action: { appendToDraft(entry.emoji) }) {
                            Text(entry.emoji)
                                .font(.system(size: 26))
                                .frame(width: 44, height: 40)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isHovered ? Color.accentColor.opacity(0.14) : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                        .opacity(isUsed ? 0.28 : 1.0)
                        .onHover { hovering in
                            hoveredEmojiID = hovering ? entry.id : nil
                        }
                        .help(entry.name + (isUsed ? " (already used)" : ""))
                        .accessibilityLabel(entry.name + (isUsed ? ", already used" : ""))
                    }
                }
                .padding(16)
            }
        }
    }

    private func appendToDraft(_ emoji: String) {
        guard (draftName + emoji).utf8.count <= EmojiWiFiGenerator.ssidMaxBytes else { return }
        draftName += emoji
    }

    private func backspace() {
        if !draftName.isEmpty { draftName.removeLast() }
    }
}
