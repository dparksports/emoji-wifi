import Foundation
import AppKit
import CoreImage.CIFilterBuiltins
import CoreImage

// MARK: - Password Generator
class PasswordGenerator {
    private static let lowerCase = "abcdefghijklmnopqrstuvwxyz"
    private static let upperCase = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    private static let digits = "0123456789"
    // No \ ; , : " — the WIFI: QR payload escapes those, and readers that
    // don't unescape display the backslash literally (Windows parity, 2026.10.24).
    private static let special = "!@#$%^&*()_+-=[]{}|.<>?"

    /// Mirrors the Windows app: length clamped to 8–63, at least one
    /// character from every selected class, rest from the union, shuffled.
    static func generateWiFiPassword(length: Int = 62, includeUppercase: Bool = true, includeLowercase: Bool = true, includeNumbers: Bool = true, includeSpecialChars: Bool = true) -> String {
        let clampedLength = min(max(length, 8), 63)
        var classes: [String] = []
        if includeLowercase { classes.append(lowerCase) }
        if includeUppercase { classes.append(upperCase) }
        if includeNumbers { classes.append(digits) }
        if includeSpecialChars { classes.append(special) }
        guard !classes.isEmpty else { return "" }

        var chars: [Character] = classes.map { $0.randomElement()! }
        let union = classes.joined()
        while chars.count < clampedLength {
            chars.append(union.randomElement()!)
        }
        chars.shuffle()
        return String(chars)
    }
}

// MARK: - Credential Validation
/// Rules shared with the Windows app via core/spec.md: SSIDs are limited to
/// 32 octets (UTF-8 bytes — an emoji costs ~4); WPA passwords are 8–63
/// characters; passwords containing the QR escape set (\ ; , : ") are
/// allowed by hand-entry but flagged, since some phone readers display the
/// payload's backslash escapes literally.
enum CredentialValidator {
    static let maxSSIDBytes = 32
    static let maxPasswordLength = 63
    static let qrEscapableCharacters: Set<Character> = ["\\", ";", ",", ":", "\""]

    static func ssidBytes(_ ssid: String) -> Int { ssid.utf8.count }

    static func isSSIDValid(_ ssid: String) -> Bool {
        !ssid.isEmpty && ssidBytes(ssid) <= maxSSIDBytes
    }

    /// Blocking problem for an SSID, or nil when it can be saved.
    static func ssidMessage(_ ssid: String) -> String? {
        if ssid.isEmpty { return "WiFi name can't be empty." }
        let bytes = ssidBytes(ssid)
        if bytes > maxSSIDBytes {
            return "Too long: \(bytes) of \(maxSSIDBytes) bytes. Routers drop SSIDs over 32 bytes — remove some characters (each emoji is ~4 bytes)."
        }
        return nil
    }

    static func isPasswordValid(_ password: String) -> Bool {
        !password.isEmpty && password.count <= maxPasswordLength
    }

    /// Blocking problem for a hand-entered password, or nil when it can be saved.
    static func passwordMessage(_ password: String) -> String? {
        if password.isEmpty { return "Password can't be empty." }
        if password.count > maxPasswordLength {
            return "Too long: WPA passwords are at most \(maxPasswordLength) characters."
        }
        return nil
    }

    /// Non-blocking caution for a hand-entered password, or nil.
    static func passwordWarning(_ password: String) -> String? {
        if password.contains(where: { qrEscapableCharacters.contains($0) }) {
            return "Contains \\ ; , : \" — the QR payload escapes these, but some phone readers display the escapes literally."
        }
        if password.count < 8 {
            return "Shorter than 8 characters is below the WPA2/WPA3 minimum; most routers will reject it."
        }
        return nil
    }
}

// MARK: - QR Code Generator
class QRCodeGenerator {
    static func generateWiFiQRCode(ssid: String, password: String) -> NSImage? {
        let wifiString = WiFiQRPayload.build(ssid: ssid, password: password)
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(wifiString.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage else { return nil }
        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: 300, height: 300))
    }

    static func parseWiFiQRCode(_ qrString: String) -> (ssid: String?, password: String?) {
        return WiFiQRPayload.parse(qrString)
    }
}

// MARK: - WiFi Joiner
class WiFiJoiner {
    static func joinWiFi(ssid: String, password: String, completion: @escaping (String) -> Void) {
        let interface: String = "en0"
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/networksetup")
        task.arguments = ["-setairportnetwork", interface, ssid, password]
        task.standardOutput = pipe
        task.standardError = pipe
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try task.run()
                task.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8), !output.isEmpty { print("Output: \(output)") }
                if task.terminationStatus == 0 {
                    DispatchQueue.main.async { completion("✅ Successfully joined network: \(ssid)!") }
                } else {
                    DispatchQueue.main.async { completion("❌ Failed to join network. Exit code: \(task.terminationStatus)") }
                }
            } catch {
                DispatchQueue.main.async { completion("⚠️ Error running networksetup: \(error)") }
            }
        }
    }
}

// MARK: - WiFi History
struct WiFiHistoryEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let wifiName: String
    let password: String
    let description: String
    let source: String
    let timestamp: Date
    
    init(id: UUID = UUID(), wifiName: String, password: String, description: String, source: String, timestamp: Date = Date()) {
        self.id = id; self.wifiName = wifiName; self.password = password
        self.description = description; self.source = source; self.timestamp = timestamp
    }
}

class HistoryManager: ObservableObject {
    static let maxEntries = 50

    @Published var entries: [WiFiHistoryEntry] = []

    private let directory: URL?

    private var fileURL: URL {
        let appDir: URL
        if let custom = directory {
            appDir = custom
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            appDir = appSupport.appendingPathComponent("EmojiWifi")
        }
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        return appDir.appendingPathComponent("history.json")
    }

    init(directory: URL? = nil) {
        self.directory = directory
        load()
    }

    func addEntry(wifiName: String, password: String, description: String, source: String) {
        let entry = WiFiHistoryEntry(wifiName: wifiName, password: password, description: description, source: source)
        entries.insert(entry, at: 0)
        if entries.count > HistoryManager.maxEntries {
            entries.removeLast(entries.count - HistoryManager.maxEntries)
        }
        save()
    }
    
    func deleteEntry(_ entry: WiFiHistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }
    
    func clearAll() { entries.removeAll(); save() }
    
    private func save() {
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(entries) { try? data.write(to: fileURL) }
    }
    
    private func load() {
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([WiFiHistoryEntry].self, from: data) else { return }
        entries = decoded
    }
}
