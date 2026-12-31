import SwiftUI
import AppKit
import AVFoundation
import CoreImage
import UniformTypeIdentifiers

// MARK: - Generate View
struct GenerateView: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 24) {
                WiFiPassCard(appModel: appModel)
                    .frame(minWidth: 360, maxWidth: 480)

                GeneratorOptionsPanel(appModel: appModel)
                    .frame(minWidth: 280, maxWidth: 360)
            }
            .padding(24)
            .frame(maxWidth: 920)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

// MARK: - Wi-Fi Pass Card (Hero)
struct WiFiPassCard: View {
    @ObservedObject var appModel: AppModel
    @State private var revealPassword = true
    @State private var copiedSSID = false
    @State private var copiedPassword = false
    @State private var copiedQR = false

    var body: some View {
        VStack(spacing: 20) {
            // SSID Header
            VStack(spacing: 6) {
                Text(appModel.generatedWiFiName.isEmpty ? "—" : appModel.generatedWiFiName)
                    .font(.system(size: 38))
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)
                    .padding(.top, 4)

                HStack(spacing: 6) {
                    if !appModel.generatedDescription.isEmpty {
                        Text(appModel.generatedDescription)
                            .foregroundStyle(.secondary)
                    }
                    if !appModel.generatedWiFiName.isEmpty {
                        Text("•")
                            .foregroundStyle(.tertiary)
                        Text("\(appModel.generatedWiFiName.utf8.count)/\(CredentialValidator.maxSSIDBytes) bytes")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.caption)

                HStack(spacing: 8) {
                    CopyBadgeButton(
                        title: "Copy Name",
                        isCopied: copiedSSID,
                        action: {
                            appModel.copyToClipboard(appModel.generatedWiFiName)
                            flashCopyFlag($copiedSSID)
                        }
                    )
                    .disabled(appModel.generatedWiFiName.isEmpty)

                    Button {
                        appModel.editingCredential = .name
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(appModel.generatedWiFiName.isEmpty)
                }
                .padding(.top, 4)
            }

            Divider()

            // QR Code
            VStack(spacing: 12) {
                if let qrImage = appModel.qrCodeImage {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 184, height: 184)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                        )
                        .draggable(Image(nsImage: qrImage))
                        .help("Drag or scan with your phone's camera to join")

                    HStack(spacing: 8) {
                        CopyBadgeButton(
                            title: "Copy QR",
                            isCopied: copiedQR,
                            action: {
                                appModel.copyQRCodeToClipboard()
                                flashCopyFlag($copiedQR)
                            }
                        )
                        ShareLink(
                            item: Image(nsImage: qrImage),
                            preview: SharePreview(
                                appModel.generatedWiFiName.isEmpty ? "Wi-Fi QR Code" : appModel.generatedWiFiName,
                                image: Image(nsImage: qrImage)
                            )
                        ) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                } else {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.quaternary)
                        .frame(width: 216, height: 216)
                        .overlay(
                            Text("No QR Code")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        )
                }
            }

            Divider()

            // Password Row
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Password")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(appModel.generatedPassword.count) chars")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }

                HStack(spacing: 8) {
                    Group {
                        if revealPassword {
                            Text(appModel.generatedPassword)
                                .font(.system(.callout, design: .monospaced))
                                .textSelection(.enabled)
                        } else {
                            Text(String(repeating: "•", count: min(appModel.generatedPassword.count, 24)))
                                .font(.system(.callout, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        revealPassword.toggle()
                    } label: {
                        Image(systemName: revealPassword ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.borderless)
                    .help(revealPassword ? "Hide password" : "Show password")
                    .accessibilityLabel(revealPassword ? "Hide password" : "Show password")
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.quaternary.opacity(0.6))
                )

                HStack(spacing: 8) {
                    CopyBadgeButton(
                        title: "Copy Password",
                        isCopied: copiedPassword,
                        action: {
                            appModel.copyToClipboard(appModel.generatedPassword)
                            flashCopyFlag($copiedPassword)
                        }
                    )
                    .disabled(appModel.generatedPassword.isEmpty)

                    Button {
                        appModel.editingCredential = .password
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(appModel.generatedPassword.isEmpty)

                    Spacer()
                }
            }

            Divider()

            // Primary Actions
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Button {
                        appModel.generateWiFiName()
                    } label: {
                        Label("Generate New", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        appModel.joinCurrentNetwork()
                    } label: {
                        Label("Join Network", systemImage: "wifi")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .disabled(appModel.generatedWiFiName.isEmpty || appModel.generatedPassword.isEmpty || appModel.joinStatus == .joining)
                }

                joinStatusView
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var joinStatusView: some View {
        switch appModel.joinStatus {
        case .idle:
            EmptyView()
        case .joining:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Joining \(appModel.generatedWiFiName)…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 2)
        case .success(let message):
            Label(message, systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(.green)
                .padding(.top, 2)
        case .failure(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
    }

    private func flashCopyFlag(_ flag: Binding<Bool>) {
        withAnimation(.easeInOut(duration: 0.15)) { flag.wrappedValue = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeInOut(duration: 0.2)) { flag.wrappedValue = false }
        }
    }
}

// MARK: - Copy Button with Inline Checkmark Feedback
struct CopyBadgeButton: View {
    let title: String
    let isCopied: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isCopied ? "Copied" : title, systemImage: isCopied ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(isCopied ? .green : nil)
    }
}

// MARK: - Generator Options Panel
struct GeneratorOptionsPanel: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        Form {
            Section("Network Name") {
                Picker("Style", selection: $appModel.selectedStyle) {
                    ForEach(AppModel.WiFiStyle.allCases) { style in
                        Text(style.rawValue).tag(style)
                    }
                }
                .pickerStyle(.radioGroup)

                Toggle("Skip previously used emojis", isOn: $appModel.skipUsedEmojis)
                    .help("Random names avoid emojis that appear in your past network names")

                Button {
                    appModel.showCombinations = true
                } label: {
                    Label("Browse Combinations…", systemImage: "square.grid.3x3")
                }
            }

            Section("Password Policy") {
                HStack {
                    Text("Length")
                    Spacer()
                    Text("\(Int(appModel.passwordLength))")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Stepper(
                        "",
                        value: $appModel.passwordLength,
                        in: 8...63,
                        step: 1
                    )
                    .labelsHidden()
                }
                .onChange(of: appModel.passwordLength) { _ in appModel.regeneratePassword() }

                Slider(value: $appModel.passwordLength, in: 8...63, step: 1)
                    .onChange(of: appModel.passwordLength) { _ in appModel.regeneratePassword() }

                Toggle("Uppercase (A–Z)", isOn: $appModel.includeUppercase)
                    .onChange(of: appModel.includeUppercase) { _ in appModel.regeneratePassword() }
                Toggle("Lowercase (a–z)", isOn: $appModel.includeLowercase)
                    .onChange(of: appModel.includeLowercase) { _ in appModel.regeneratePassword() }
                Toggle("Numbers (0–9)", isOn: $appModel.includeNumbers)
                    .onChange(of: appModel.includeNumbers) { _ in appModel.regeneratePassword() }
                Toggle("Symbols (!@#)", isOn: $appModel.includeSpecialChars)
                    .onChange(of: appModel.includeSpecialChars) { _ in appModel.regeneratePassword() }

                if !appModel.hasAnyCharacterClass {
                    Label("Select at least one character type.", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Scan View
struct ScanView: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Scan Mode", selection: $appModel.scanMode) {
                    ForEach(AppModel.ScanMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 320)
            }
            .padding(.vertical, 14)

            Divider()

            if appModel.scanMode == .importImage {
                ImportQRCodeImageView { qr in
                    appModel.handleScannedQR(qr, source: "imported")
                }
            } else {
                LiveScanQRCodeView { qr in
                    appModel.handleScannedQR(qr, source: "scanned")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

// MARK: - Import QR Code Image View
struct ImportQRCodeImageView: View {
    let onQRCodeScanned: (String) -> Void

    @State private var showingFileImporter = false
    @State private var isDropTargeted = false
    @State private var selectedImage: NSImage?
    @State private var scannedCode = ""
    @State private var scannedSSID: String?
    @State private var scannedPassword: String?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 14) {
                if let image = selectedImage {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                        )
                } else {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 42))
                        .foregroundStyle(isDropTargeted ? Color.accentColor : Color.secondary)
                }

                Text(selectedImage == nil ? "Drop a QR Code Image Here" : "QR Image Loaded")
                    .font(.headline)

                Text("Supports PNG, JPEG, HEIC, or TIFF files containing a Wi-Fi QR code.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 10) {
                    Button("Choose Image…") { showingFileImporter = true }
                        .buttonStyle(.borderedProminent)

                    if selectedImage != nil {
                        Button("Clear") { resetSelection() }
                            .buttonStyle(.bordered)
                    }
                }
            }
            .padding(32)
            .frame(maxWidth: 460)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.3),
                        style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                    )
            )
            .onDrop(of: [.image, .fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers)
            }

            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            if scannedSSID != nil || scannedPassword != nil {
                VStack(spacing: 12) {
                    if let ssid = scannedSSID {
                        HStack {
                            Text("Network").foregroundStyle(.secondary)
                            Spacer()
                            Text(ssid).font(.system(.body, design: .monospaced))
                        }
                    }
                    if let pw = scannedPassword {
                        HStack {
                            Text("Password").foregroundStyle(.secondary)
                            Spacer()
                            Text(pw).font(.system(.body, design: .monospaced))
                        }
                    }
                    Button("Use This Wi-Fi") {
                        onQRCodeScanned(scannedCode)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: 460)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.regularMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
            }

            Spacer()
        }
        .padding(24)
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                loadImage(from: url)
            }
        }
    }

    private func resetSelection() {
        selectedImage = nil
        scannedCode = ""
        scannedSSID = nil
        scannedPassword = nil
        errorMessage = nil
    }

    private func loadImage(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let image = NSImage(contentsOf: url) else {
            errorMessage = "Could not open the selected image."
            return
        }
        selectedImage = image
        processQRCode(from: image)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        if let fileProvider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) {
            fileProvider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                DispatchQueue.main.async { self.loadImage(from: url) }
            }
            return true
        }
        if let imgProvider = providers.first(where: { $0.canLoadObject(ofClass: NSImage.self) }) {
            imgProvider.loadObject(ofClass: NSImage.self) { object, _ in
                guard let image = object as? NSImage else { return }
                DispatchQueue.main.async {
                    self.selectedImage = image
                    self.processQRCode(from: image)
                }
            }
            return true
        }
        return false
    }

    private func processQRCode(from image: NSImage) {
        errorMessage = nil
        scannedSSID = nil
        scannedPassword = nil
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            errorMessage = "Unable to read image pixels."
            return
        }
        let ciImage = CIImage(cgImage: cgImage)
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: CIContext(),
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        guard let features = detector?.features(in: ciImage) as? [CIQRCodeFeature],
              let feature = features.first,
              let payload = feature.messageString,
              !payload.isEmpty else {
            errorMessage = "No QR code found in this image."
            return
        }
        scannedCode = payload
        let (ssid, password) = QRCodeGenerator.parseWiFiQRCode(payload)
        if ssid == nil && password == nil {
            errorMessage = "Found a QR code, but it is not a Wi-Fi (WIFI:) payload."
            return
        }
        scannedSSID = ssid
        scannedPassword = password
    }
}

// MARK: - Live Scan QR Code View
struct LiveScanQRCodeView: View {
    let onQRCodeScanned: (String) -> Void

    @State private var authStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var hasCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified) != nil
    @State private var isScanning = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            if !hasCamera {
                VStack(spacing: 12) {
                    Image(systemName: "video.slash")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No Camera Available")
                        .font(.headline)
                    Text("Connect a camera or switch to Import Image to scan a QR code.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
            } else if authStatus == .denied || authStatus == .restricted {
                VStack(spacing: 12) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 40))
                        .foregroundStyle(.orange)
                    Text("Camera Access Required")
                        .font(.headline)
                    Text("Allow EmojiWifi to use your camera in System Settings → Privacy & Security → Camera.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                    Button("Open System Settings") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
            } else if isScanning {
                ZStack {
                    CameraQRScannerView { payload in
                        isScanning = false
                        onQRCodeScanned(payload)
                    }
                    .frame(width: 420, height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.75), lineWidth: 2)
                        .frame(width: 180, height: 180)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                )

                Text("Hold a Wi-Fi QR code in front of the camera")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Stop Camera") { isScanning = false }
                    .buttonStyle(.bordered)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 42))
                        .foregroundStyle(Color.accentColor)
                    Text("Live Camera Scanning")
                        .font(.headline)
                    Text("Point a phone or printed Wi-Fi QR code at your Mac's camera.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Start Camera") { requestAndStart() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
                .padding(32)
                .frame(maxWidth: 420)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.regularMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
            }

            Spacer()
        }
        .padding(24)
        .onAppear {
            authStatus = AVCaptureDevice.authorizationStatus(for: .video)
            hasCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified) != nil
        }
    }

    private func requestAndStart() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .authorized {
            isScanning = true
        } else if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    authStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    isScanning = granted
                }
            }
        } else {
            authStatus = status
        }
    }
}

// MARK: - Camera QR Scanner (SwiftUI wrapper)
struct CameraQRScannerView: NSViewRepresentable {
    let onQRCodeDetected: (String) -> Void
    func makeNSView(context: Context) -> CameraPreviewNSView {
        let v = CameraPreviewNSView()
        v.onQRCodeDetected = onQRCodeDetected
        return v
    }
    func updateNSView(_ nsView: CameraPreviewNSView, context: Context) {}
}

class CameraPreviewNSView: NSView {
    var captureSession: AVCaptureSession?
    var previewLayer: AVCaptureVideoPreviewLayer?
    var videoOutput: AVCaptureVideoDataOutput?
    var onQRCodeDetected: ((String) -> Void)?

    override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true }
    required init?(coder: NSCoder) { super.init(coder: coder); wantsLayer = true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { startCamera() } else { stopCamera() }
    }

    private func startCamera() {
        let session = AVCaptureSession()
        session.beginConfiguration()
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified) else { return }
        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) { session.addInput(input) }
            let output = AVCaptureVideoDataOutput()
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCMPixelFormat_32BGRA]
            output.alwaysDiscardsLateVideoFrames = true
            if session.canAddOutput(output) { session.addOutput(output) }
            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.backgroundColor = NSColor.black.cgColor
            DispatchQueue.main.async {
                self.previewLayer = layer
                layer.frame = self.bounds
                self.layer?.addSublayer(layer)
            }
            session.commitConfiguration()
            self.captureSession = session
            self.videoOutput = output
            output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "cameraQueue"))
            DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
        } catch {
            print("Camera error: \(error)")
        }
    }

    func stopCamera() {
        captureSession?.stopRunning()
        captureSession = nil
        videoOutput = nil
        previewLayer?.removeFromSuperlayer()
        previewLayer = nil
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        super.resizeSubviews(withOldSize: oldSize)
        previewLayer?.frame = bounds
    }
}

extension CameraPreviewNSView: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: CIContext(),
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        guard let features = detector?.features(in: ciImage) as? [CIQRCodeFeature],
              let qr = features.first,
              let payload = qr.messageString else { return }
        DispatchQueue.main.async {
            self.stopCamera()
            self.onQRCodeDetected?(payload)
        }
    }
}

// MARK: - History View
struct HistoryView: View {
    @ObservedObject var appModel: AppModel
    @State private var searchText = ""
    @State private var selectedEntryID: WiFiHistoryEntry.ID?
    @State private var confirmClearAll = false

    private var filteredEntries: [WiFiHistoryEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return appModel.historyManager.entries }
        return appModel.historyManager.entries.filter {
            $0.wifiName.lowercased().contains(query) ||
            $0.description.lowercased().contains(query) ||
            $0.source.lowercased().contains(query)
        }
    }

    var body: some View {
        Group {
            if appModel.historyManager.entries.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No History Yet")
                        .font(.headline)
                    Text("Generated, edited, and scanned Wi-Fi networks will appear here.")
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
                    Text("No Matching Networks")
                        .font(.headline)
                    Button("Clear Search") { searchText = "" }
                        .buttonStyle(.bordered)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Table(filteredEntries, selection: $selectedEntryID) {
                    TableColumn("Network") { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.wifiName)
                                .font(.title3)
                            if !entry.description.isEmpty {
                                Text(entry.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                        .contextMenu { entryContextMenu(entry) }
                    }
                    .width(min: 180, ideal: 260)

                    TableColumn("Source") { entry in
                        Text(entry.source.capitalized)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                Capsule().fill(badgeColor(entry.source).opacity(0.15))
                            )
                            .foregroundStyle(badgeColor(entry.source))
                    }
                    .width(min: 80, max: 110)

                    TableColumn("Added") { entry in
                        Text(entry.timestamp, style: .relative)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .width(min: 90, max: 140)

                    TableColumn("Actions") { entry in
                        HStack(spacing: 6) {
                            Button { appModel.reuse(entry) } label: {
                                Image(systemName: "arrow.uturn.left")
                            }
                            .buttonStyle(.borderless)
                            .help("Use this network")

                            Button { appModel.copyToClipboard(entry.wifiName, label: "WiFi Name") } label: {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                            .help("Copy WiFi Name")

                            Button(role: .destructive) {
                                appModel.historyManager.deleteEntry(entry)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(.red)
                            .help("Delete entry")
                        }
                    }
                    .width(min: 90, max: 110)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        .searchable(text: $searchText, placement: .toolbar, prompt: "Search history")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(role: .destructive) {
                    confirmClearAll = true
                } label: {
                    Label("Clear All", systemImage: "trash")
                }
                .disabled(appModel.historyManager.entries.isEmpty)
                .help("Clear all history entries")
            }
        }
        .confirmationDialog(
            "Clear All History?",
            isPresented: $confirmClearAll,
            titleVisibility: .visible
        ) {
            Button("Clear All", role: .destructive) {
                appModel.historyManager.clearAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all saved network names and passwords from EmojiWifi history.")
        }
    }

    @ViewBuilder
    private func entryContextMenu(_ entry: WiFiHistoryEntry) -> some View {
        Button("Use This Network") { appModel.reuse(entry) }
        Divider()
        Button("Copy WiFi Name") { appModel.copyToClipboard(entry.wifiName, label: "WiFi Name") }
        Button("Copy Password") { appModel.copyToClipboard(entry.password, label: "Password") }
        Divider()
        Button("Delete", role: .destructive) { appModel.historyManager.deleteEntry(entry) }
    }

    private func badgeColor(_ source: String) -> Color {
        switch source {
        case "generated": return .blue
        case "scanned": return .green
        case "edited": return .purple
        default: return .orange
        }
    }
}

// MARK: - Combinations Sheet
struct CombinationsSheet: View {
    @ObservedObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var hoveredName: String?

    private var filteredCombinations: [(name: String, emojis: String)] {
        let all = EmojiWiFiGenerator.getAllCombinations()
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return all }
        return all.filter {
            $0.name.lowercased().contains(query) || $0.emojis.contains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Emoji Combinations")
                    .font(.title2.weight(.semibold))
                Spacer()
                TextField("Search combinations…", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
            }
            .padding(20)

            Divider()

            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(filteredCombinations, id: \.name) { combo in
                        let isHovered = hoveredName == combo.name
                        Button {
                            appModel.finalizeSelection(name: combo.emojis, description: combo.name)
                            appModel.copyToClipboard(combo.emojis, label: "WiFi Name")
                            appModel.selectedView = .generate
                            dismiss()
                        } label: {
                            VStack(spacing: 8) {
                                Text(combo.emojis)
                                    .font(.system(size: 26))
                                    .lineLimit(1)
                                Text(combo.name)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isHovered ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isHovered ? Color.accentColor.opacity(0.5) : Color.primary.opacity(0.06), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .onHover { hoveredName = $0 ? combo.name : nil }
                    }
                }
                .padding(20)
            }

            Divider()

            HStack {
                Text("\(filteredCombinations.count) combinations")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(minWidth: 620, minHeight: 500)
    }
}

// MARK: - Credential Edit Sheet
/// Hand-entry for the network name or password, with the shared-spec rules
/// from CredentialValidator surfaced live.
struct CredentialEditSheet: View {
    enum Field { case name, password }

    let field: Field
    let initialValue: String
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var value = ""
    @State private var showPassword = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(field == .name ? "Edit Wi-Fi Name" : "Edit Wi-Fi Password")
                .font(.title3.weight(.semibold))

            VStack(alignment: .leading, spacing: 8) {
                if field == .name {
                    TextField("Wi-Fi name", text: $value)
                        .font(.system(.title3, design: .monospaced))
                        .textFieldStyle(.roundedBorder)
                } else {
                    HStack(spacing: 8) {
                        Group {
                            if showPassword {
                                TextField("Password", text: $value)
                            } else {
                                SecureField("Password", text: $value)
                            }
                        }
                        .font(.system(.title3, design: .monospaced))
                        .textFieldStyle(.roundedBorder)

                        Button(showPassword ? "Hide" : "Show") { showPassword.toggle() }
                            .buttonStyle(.bordered)
                    }
                }

                if let error = errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.callout)
                } else if let warning = warningMessage {
                    Label(warning, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                } else {
                    Text(field == .name
                         ? "Up to \(CredentialValidator.maxSSIDBytes) bytes — each emoji counts as ~4 bytes."
                         : "WPA passwords are 8–63 characters. You can also paste a password from your router.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    onSave(value)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
            }
        }
        .padding(20)
        .frame(minWidth: 460, minHeight: 190)
        .onAppear { value = initialValue }
    }

    private var isValid: Bool {
        field == .name ? CredentialValidator.isSSIDValid(value) : CredentialValidator.isPasswordValid(value)
    }

    private var errorMessage: String? {
        field == .name ? CredentialValidator.ssidMessage(value) : CredentialValidator.passwordMessage(value)
    }

    private var warningMessage: String? {
        field == .name ? nil : CredentialValidator.passwordWarning(value)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @ObservedObject var appModel: AppModel

    var body: some View {
        Form {
            Section("Generator Defaults") {
                Toggle("Skip previously used emojis", isOn: $appModel.skipUsedEmojis)
                    .help("Avoids emojis that already appear in your network history")
            }

            Section("Default Password Policy") {
                HStack {
                    Text("Length: \(Int(appModel.passwordLength))")
                    Slider(value: $appModel.passwordLength, in: 8...63, step: 1)
                }
                Toggle("Uppercase (A–Z)", isOn: $appModel.includeUppercase)
                Toggle("Lowercase (a–z)", isOn: $appModel.includeLowercase)
                Toggle("Numbers (0–9)", isOn: $appModel.includeNumbers)
                Toggle("Symbols (!@#)", isOn: $appModel.includeSpecialChars)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420, height: 300)
    }
}
