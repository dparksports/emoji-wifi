import SwiftUI
import AppKit

// MARK: - Main Content View
struct ContentView: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        NavigationSplitView {
            List(AppModel.ViewTab.allCases, selection: $appModel.selectedView) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 260)
            .safeAreaInset(edge: .bottom) {
                if !appModel.generatedWiFiName.isEmpty {
                    SidebarCurrentNetworkPill(appModel: appModel)
                }
            }
        } detail: {
            detailContent
                .navigationTitle(currentTitle)
                .navigationSubtitle(currentSubtitle)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        if appModel.selectedView == .generate {
                            Button {
                                appModel.showCombinations = true
                            } label: {
                                Label("Combinations", systemImage: "square.grid.3x3")
                            }
                            .help("Browse curated emoji combinations")

                            Button {
                                appModel.generateWiFiName()
                            } label: {
                                Label("Generate", systemImage: "sparkles")
                            }
                            .help("Generate a new Wi-Fi name (⌘R)")
                        }
                    }
                }
        }
        .frame(minWidth: 780, minHeight: 580)
        .sheet(isPresented: $appModel.showCombinations) {
            CombinationsSheet(appModel: appModel)
        }
        .sheet(item: $appModel.editingCredential) { target in
            CredentialEditSheet(
                field: target == .name ? .name : .password,
                initialValue: target == .name ? appModel.generatedWiFiName : appModel.generatedPassword,
                onSave: { newValue in
                    if target == .name {
                        appModel.saveEditedName(newValue)
                    } else {
                        appModel.saveEditedPassword(newValue)
                    }
                }
            )
        }
        .overlay(alignment: .bottom) {
            if let message = appModel.toastMessage {
                Label(
                    message,
                    systemImage: appModel.toastIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"
                )
                .font(.callout.weight(.medium))
                .foregroundStyle(appModel.toastIsError ? .red : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
                .overlay(
                    Capsule().stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                .padding(.bottom, 22)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            if appModel.generatedWiFiName.isEmpty {
                appModel.generateWiFiName()
            }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch appModel.selectedView ?? .generate {
        case .generate:
            GenerateView(appModel: appModel)
        case .picker:
            EmojiPickerView(usedEmojis: appModel.usedEmojis) { name in
                appModel.finalizeSelection(name: name, description: "Custom emoji name")
                appModel.selectedView = .generate
            }
        case .scan:
            ScanView(appModel: appModel)
        case .history:
            HistoryView(appModel: appModel)
        }
    }

    private var currentTitle: String {
        (appModel.selectedView ?? .generate).rawValue
    }

    private var currentSubtitle: String {
        switch appModel.selectedView ?? .generate {
        case .generate:
            return appModel.generatedWiFiName.isEmpty ? "Create an emoji Wi-Fi network" : "Active: \(appModel.generatedWiFiName)"
        case .picker:
            return "\(EmojiWiFiGenerator.catalog.count) emojis available"
        case .scan:
            return "Import or scan a Wi-Fi QR code"
        case .history:
            let count = appModel.historyManager.entries.count
            return count == 1 ? "1 saved network" : "\(count) saved networks"
        }
    }
}

// MARK: - Sidebar Current Network Pill
private struct SidebarCurrentNetworkPill: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Active Network")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(appModel.generatedWiFiName)
                    .font(.body)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                appModel.copyToClipboard(appModel.generatedWiFiName, label: "WiFi Name")
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .help("Copy active Wi-Fi name")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.6))
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }
}

// MARK: - App Entry Point
@main
struct EmojiWifiApp: App {
    @StateObject private var appModel = AppModel()

    init() {
        EmojiWiFiGenerator.initializeFromCSV()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(appModel: appModel)
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 940, height: 660)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Generate New Wi-Fi Name") {
                    appModel.generateWiFiName()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            CommandGroup(after: .pasteboard) {
                Divider()
                Button("Copy Wi-Fi Name") {
                    appModel.copyToClipboard(appModel.generatedWiFiName, label: "WiFi Name")
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(appModel.generatedWiFiName.isEmpty)

                Button("Copy Password") {
                    appModel.copyToClipboard(appModel.generatedPassword, label: "Password")
                }
                .keyboardShortcut("c", modifiers: [.command, .option])
                .disabled(appModel.generatedPassword.isEmpty)
            }
            CommandMenu("Navigate") {
                Button("Generate") { appModel.selectedView = .generate }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Emoji Picker") { appModel.selectedView = .picker }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Scan QR Code") { appModel.selectedView = .scan }
                    .keyboardShortcut("3", modifiers: .command)
                Button("History") { appModel.selectedView = .history }
                    .keyboardShortcut("4", modifiers: .command)
            }
        }

        Settings {
            SettingsView(appModel: appModel)
        }

        MenuBarExtra(
            appModel.generatedWiFiName.isEmpty ? "EmojiWifi" : appModel.generatedWiFiName,
            systemImage: "wifi"
        ) {
            if !appModel.generatedWiFiName.isEmpty {
                Text("Network: \(appModel.generatedWiFiName)")
                Button("Copy Wi-Fi Name") {
                    appModel.copyToClipboard(appModel.generatedWiFiName, label: "WiFi Name")
                }
                Button("Copy Password") {
                    appModel.copyToClipboard(appModel.generatedPassword, label: "Password")
                }
                Button("Copy QR Code") {
                    appModel.copyQRCodeToClipboard()
                }
                Divider()
            }
            Button("Generate New") {
                appModel.generateWiFiName()
            }
            Button("Open EmojiWifi") {
                NSApp.activate(ignoringOtherApps: true)
            }
            Divider()
            Button("Quit EmojiWifi") {
                NSApp.terminate(nil)
            }
        }
    }
}
