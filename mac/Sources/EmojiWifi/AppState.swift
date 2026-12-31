import SwiftUI
import AppKit
import Combine

/// Shared application state for the main window, menu commands, Settings, and MenuBarExtra.
final class AppModel: ObservableObject {
    enum ViewTab: String, CaseIterable, Identifiable {
        case generate = "Generate"
        case picker = "Emoji Picker"
        case scan = "Scan"
        case history = "History"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .generate: return "sparkles"
            case .picker: return "face.smiling"
            case .scan: return "qrcode.viewfinder"
            case .history: return "clock.arrow.circlepath"
            }
        }
    }

    enum WiFiStyle: String, CaseIterable, Identifiable {
        case combination = "Combination"
        case single = "Single Emoji"
        case random = "Random Length"

        var id: String { rawValue }
    }

    enum ScanMode: String, CaseIterable, Identifiable {
        case importImage = "Import Image"
        case liveCamera = "Live Camera"

        var id: String { rawValue }
    }

    enum EditTarget: String, Identifiable {
        case name, password
        var id: String { rawValue }
    }

    enum JoinStatus: Equatable {
        case idle
        case joining
        case success(String)
        case failure(String)
    }

    // MARK: - Navigation & Sheets
    @Published var selectedView: ViewTab? = .generate
    @Published var scanMode: ScanMode = .importImage
    @Published var showCombinations = false
    @Published var editingCredential: EditTarget?

    // MARK: - Generated Network State
    @Published var generatedWiFiName = ""
    @Published var generatedDescription = ""
    @Published var generatedPassword = ""
    @Published var qrCodeImage: NSImage?
    @Published var joinStatus: JoinStatus = .idle

    // MARK: - Generator Options (backed by UserDefaults for Settings parity)
    @AppStorage("defaultPasswordLength") var passwordLength: Double = 62
    @AppStorage("defaultIncludeUppercase") var includeUppercase = true
    @AppStorage("defaultIncludeLowercase") var includeLowercase = true
    @AppStorage("defaultIncludeNumbers") var includeNumbers = true
    @AppStorage("defaultIncludeSpecialChars") var includeSpecialChars = true
    @AppStorage("defaultSkipUsedEmojis") var skipUsedEmojis = true
    @Published var selectedStyle: WiFiStyle = .combination

    // MARK: - Transient Feedback
    @Published var toastMessage: String?
    @Published var toastIsError = false
    private var toastWorkItem: DispatchWorkItem?

    // MARK: - History
    let historyManager = HistoryManager()
    private var cancellables = Set<AnyCancellable>()

    init() {
        // Forward HistoryManager changes so views observing AppModel update.
        historyManager.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var usedEmojis: Set<String> {
        EmojiWiFiGenerator.findUsedEmojis(in: historyManager.entries.map { $0.wifiName })
    }

    var hasAnyCharacterClass: Bool {
        includeUppercase || includeLowercase || includeNumbers || includeSpecialChars
    }

    // MARK: - Actions
    func generateWiFiName() {
        let used = skipUsedEmojis ? usedEmojis : []
        switch selectedStyle {
        case .combination:
            let combo = EmojiWiFiGenerator.getRandomCombination()
            finalizeSelection(name: combo.emojis, description: combo.name)
        case .single:
            let emoji = EmojiWiFiGenerator.generateSingleEmojiWiFiName(excluding: used)
            finalizeSelection(name: emoji, description: EmojiWiFiGenerator.getSingleEmojiDescription(emoji))
        case .random:
            let name = EmojiWiFiGenerator.generateRandomLengthEmojiWiFiName(excluding: used)
            finalizeSelection(name: name, description: "Random combination of emojis")
        }
    }

    func regeneratePassword() {
        guard !generatedWiFiName.isEmpty, hasAnyCharacterClass else { return }
        generatedPassword = PasswordGenerator.generateWiFiPassword(
            length: Int(passwordLength),
            includeUppercase: includeUppercase,
            includeLowercase: includeLowercase,
            includeNumbers: includeNumbers,
            includeSpecialChars: includeSpecialChars
        )
        refreshQRCode()
    }

    func finalizeSelection(name: String, description: String) {
        generatedWiFiName = name
        generatedDescription = description
        joinStatus = .idle
        let pw = PasswordGenerator.generateWiFiPassword(
            length: Int(passwordLength),
            includeUppercase: includeUppercase,
            includeLowercase: includeLowercase,
            includeNumbers: includeNumbers,
            includeSpecialChars: includeSpecialChars
        )
        generatedPassword = pw
        refreshQRCode()
        historyManager.addEntry(wifiName: name, password: pw, description: description, source: "generated")
    }

    func saveEditedName(_ newName: String) {
        generatedWiFiName = newName
        generatedDescription = "Custom name"
        joinStatus = .idle
        refreshQRCode()
        historyManager.addEntry(wifiName: newName, password: generatedPassword, description: "Custom name", source: "edited")
    }

    func saveEditedPassword(_ newPassword: String) {
        generatedPassword = newPassword
        joinStatus = .idle
        refreshQRCode()
        historyManager.addEntry(wifiName: generatedWiFiName, password: newPassword, description: generatedDescription, source: "edited")
    }

    func reuse(_ entry: WiFiHistoryEntry) {
        generatedWiFiName = entry.wifiName
        generatedPassword = entry.password
        generatedDescription = entry.description
        joinStatus = .idle
        refreshQRCode()
        selectedView = .generate
    }

    func handleScannedQR(_ qrString: String, source: String) {
        let (ssid, password) = QRCodeGenerator.parseWiFiQRCode(qrString)
        if let s = ssid {
            generatedWiFiName = s
            generatedDescription = "\(source == "imported" ? "Imported" : "Scanned") from QR code"
        }
        if let p = password {
            generatedPassword = p
        }
        joinStatus = .idle
        refreshQRCode()
        if let s = ssid, let p = password {
            historyManager.addEntry(
                wifiName: s,
                password: p,
                description: "\(source == "imported" ? "Imported" : "Scanned") from QR code",
                source: source
            )
        }
        selectedView = .generate
        showToast("QR Code \(source)")
    }

    func joinCurrentNetwork() {
        guard !generatedWiFiName.isEmpty, !generatedPassword.isEmpty else { return }
        joinStatus = .joining
        WiFiJoiner.joinWiFi(ssid: generatedWiFiName, password: generatedPassword) { [weak self] rawResult in
            guard let self else { return }
            if rawResult.contains("✅") {
                self.joinStatus = .success("Joined \(self.generatedWiFiName)")
            } else {
                let cleaned = rawResult
                    .replacingOccurrences(of: "❌ ", with: "")
                    .replacingOccurrences(of: "⚠️ ", with: "")
                self.joinStatus = .failure(cleaned)
            }
        }
    }

    func refreshQRCode() {
        guard !generatedWiFiName.isEmpty, !generatedPassword.isEmpty else {
            qrCodeImage = nil
            return
        }
        qrCodeImage = QRCodeGenerator.generateWiFiQRCode(ssid: generatedWiFiName, password: generatedPassword)
    }

    func copyToClipboard(_ text: String, label: String? = nil) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        if let label { showToast("Copied \(label)") }
    }

    func copyQRCodeToClipboard() {
        guard let img = qrCodeImage else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([img])
        showToast("Copied QR Code")
    }

    func showToast(_ message: String, isError: Bool = false) {
        toastWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            toastMessage = message
            toastIsError = isError
        }
        let item = DispatchWorkItem { [weak self] in
            withAnimation(.easeIn(duration: 0.25)) {
                self?.toastMessage = nil
            }
        }
        toastWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: item)
    }
}
