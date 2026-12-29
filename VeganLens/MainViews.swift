import Foundation
import SwiftUI
import Charts
import SwiftData
import AVFoundation
import AudioToolbox
import UIKit
import Translation

private func cacheAgeText(_ date: Date) -> String {
    let age = cacheAge(from: date)
    switch age.unit {
    case .seconds:
        return LF("cache_age_seconds", age.value)
    case .minute:
        return L("cache_age_minute")
    case .minutes:
        return LF("cache_age_minutes", age.value)
    case .hour:
        return L("cache_age_hour")
    case .hours:
        return LF("cache_age_hours", age.value)
    case .day:
        return L("cache_age_day")
    case .days:
        return LF("cache_age_days", age.value)
    }
}

struct ScannerView: View {
    @AppStorage(ScannerPreferences.hapticsEnabledKey) private var hapticsEnabled = true
    @AppStorage(ScannerPreferences.soundEnabledKey) private var soundEnabled = false
    @Binding var isScannerRunning: Bool
    @Binding var chainScanningEnabled: Bool
    @ObservedObject var chainSession: ChainScanSession
    let onDetectedBarcode: (String) -> Void
    let onChainDetected: (String) -> Void
    let onChainRetry: (String) -> Void
    let onChainClear: () -> Void
    let onChainEntrySelected: (String) -> Void
    let onPhotoAnalysis: () -> Void
    let onDishPhoto: () -> Void

    @State private var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var isRequestingAccess = false
    @State private var detectedBarcode: String?
    @State private var showingDetectionConfirmation = false
    @State private var pendingNavigationTask: Task<Void, Never>?
    @State private var showingManualBarcodeEntry = false
    @State private var didSubmitManualBarcode = false
    @State private var cameraReady = false
    @State private var hasTorch = false
    @State private var torchOn = false
    @State private var zoomFactor: CGFloat = 1
    @State private var zoomDeviceMin: CGFloat = 1
    @State private var zoomDeviceMax: CGFloat = 1
    @State private var zoomGestureStart: CGFloat?

    private var showingChainSummary: Bool {
        !chainScanningEnabled && !chainSession.sessionEntries.isEmpty
    }

    var body: some View {
        ZStack {
            if showingChainSummary {
                ChainScanSummaryView(
                    entries: chainSession.sessionEntries,
                    onEntrySelected: onChainEntrySelected,
                    onRetry: onChainRetry,
                    onDone: {
                        onChainClear()
                        isScannerRunning = authorizationStatus == .authorized
                    }
                )
                .onAppear { isScannerRunning = false }
            } else if authorizationStatus == .authorized {
                BarcodeScannerView(
                    isRunning: $isScannerRunning,
                    torchOn: $torchOn,
                    zoomFactor: $zoomFactor,
                    onDetected: handleDetection,
                    onCameraReady: { available, deviceMin, deviceMax in
                        hasTorch = available
                        zoomDeviceMin = deviceMin
                        zoomDeviceMax = usableMaxZoomFactor(deviceMax)
                        cameraReady = true
                    }
                )
                .ignoresSafeArea()

                ScannerOverlayView(
                    showingDetectionConfirmation: showingDetectionConfirmation,
                    chainScanningEnabled: $chainScanningEnabled,
                    chainEntries: chainSession.sessionEntries,
                    onChainEntrySelected: onChainEntrySelected,
                    onChainRetry: onChainRetry,
                    onChainClear: onChainClear,
                    onManualEntry: presentManualBarcodeEntry,
                    onPhotoAnalysis: onPhotoAnalysis,
                    onDishPhoto: onDishPhoto,
                    cameraReady: cameraReady,
                    hasTorch: hasTorch,
                    torchOn: $torchOn,
                    zoomFactor: $zoomFactor,
                    zoomDeviceMin: zoomDeviceMin,
                    zoomDeviceMax: zoomDeviceMax
                )
            } else {
                CameraPermissionView(
                    status: authorizationStatus,
                    isRequestingAccess: isRequestingAccess,
                    onRequestAccess: requestCameraAccess,
                    onOpenSettings: openSettings,
                    onManualEntry: presentManualBarcodeEntry,
                    onPhotoAnalysis: onPhotoAnalysis,
                    onDishPhoto: onDishPhoto
                )
                .padding()
                .safeAreaInset(edge: .bottom) {
                    if !chainSession.entries.isEmpty {
                        Button(L("scanner_chain_finish")) { chainScanningEnabled = false }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .onAppear {
            updateAuthorizationState()
        }
        .onChange(of: isScannerRunning) { _, newValue in
            if newValue {
                detectedBarcode = nil
                showingDetectionConfirmation = false
                pendingNavigationTask?.cancel()
                cameraReady = false
                hasTorch = false
                torchOn = false
                zoomFactor = 1
                zoomDeviceMin = 1
                zoomDeviceMax = 1
                zoomGestureStart = nil
            } else {
                torchOn = false
                zoomFactor = 1
                zoomGestureStart = nil
            }
        }
        .onChange(of: authorizationStatus) { _, newValue in
            isScannerRunning = newValue == .authorized
        }
        .onDisappear {
            pendingNavigationTask?.cancel()
            torchOn = false
            zoomFactor = 1
        }
        .simultaneousGesture(
            MagnificationGesture()
                .onChanged { scale in
                    if zoomGestureStart == nil {
                        zoomGestureStart = zoomFactor
                    }
                    let start = zoomGestureStart ?? zoomFactor
                    zoomFactor = clampedZoomFactor(
                        start * scale,
                        deviceMin: zoomDeviceMin,
                        deviceMax: zoomDeviceMax
                    )
                }
                .onEnded { _ in
                    zoomGestureStart = nil
                }
        )
        .sheet(isPresented: $showingManualBarcodeEntry) {
            ManualBarcodeEntrySheet { barcode in
                handleManualBarcodeEntry(barcode)
            }
            .onDisappear {
                if !didSubmitManualBarcode && authorizationStatus == .authorized {
                    isScannerRunning = true
                }
            }
        }
    }

    private func playDetectionFeedback() {
        if hapticsEnabled {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        if soundEnabled {
            AudioServicesPlaySystemSound(1104)
        }
    }

    private func handleDetection(_ barcode: String) {
        guard !showingChainSummary else { return }
        if chainScanningEnabled {
            guard chainSession.register(barcode: barcode) else { return }
            playDetectionFeedback()
            onChainDetected(barcode)
            detectedBarcode = nil
            isScannerRunning = true
            return
        }

        guard detectedBarcode == nil else { return }
        detectedBarcode = barcode
        isScannerRunning = false
        withAnimation(.easeInOut(duration: 0.2)) {
            showingDetectionConfirmation = true
        }

        playDetectionFeedback()

        pendingNavigationTask?.cancel()
        pendingNavigationTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(320))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                showingDetectionConfirmation = false
            }
            onDetectedBarcode(barcode)
        }
    }

    private func updateAuthorizationState() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        authorizationStatus = status

        if status == .notDetermined {
            requestCameraAccess()
        }

        isScannerRunning = status == .authorized && !showingChainSummary
    }

    private func requestCameraAccess() {
        guard !isRequestingAccess else { return }
        isRequestingAccess = true

        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                isRequestingAccess = false
                authorizationStatus = granted ? .authorized : .denied
                isScannerRunning = granted
            }
        }
    }

    private func handleManualBarcodeEntry(_ barcode: String) {
        didSubmitManualBarcode = true
        isScannerRunning = chainScanningEnabled && authorizationStatus == .authorized
        showingManualBarcodeEntry = false
        if chainScanningEnabled {
            guard chainSession.register(barcode: barcode) else { return }
            onChainDetected(barcode)
        } else {
            onDetectedBarcode(barcode)
        }
    }

    private func presentManualBarcodeEntry() {
        didSubmitManualBarcode = false
        detectedBarcode = nil
        showingDetectionConfirmation = false
        pendingNavigationTask?.cancel()
        isScannerRunning = false
        showingManualBarcodeEntry = true
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

private struct ScannerOverlayView: View {
    let showingDetectionConfirmation: Bool
    @Binding var chainScanningEnabled: Bool
    let chainEntries: [ChainScanEntry]
    let onChainEntrySelected: (String) -> Void
    let onChainRetry: (String) -> Void
    let onChainClear: () -> Void
    let onManualEntry: () -> Void
    let onPhotoAnalysis: () -> Void
    let onDishPhoto: () -> Void
    let cameraReady: Bool
    let hasTorch: Bool
    @Binding var torchOn: Bool
    @Binding var zoomFactor: CGFloat
    let zoomDeviceMin: CGFloat
    let zoomDeviceMax: CGFloat
    @State private var helperCardHeight: CGFloat = 0
    @State private var helperCardContentHeight: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let frameWidth = min(proxy.size.width * 0.82, 320)
            let nominalFrameHeight = frameWidth * 0.62
            let gap: CGFloat = 24
            let minTop: CGFloat = 16
            let minFrameHeight: CGFloat = 96
            let cardVerticalPadding: CGFloat = 24 + 20
            let maxCardHeight = max(
                proxy.size.height * 0.55,
                proxy.size.height - minTop - minFrameHeight - 16 - gap - cardVerticalPadding
            )
            let insets = proxy.safeAreaInsets
            let availableHeight = max(0, proxy.size.height - helperCardHeight - gap)
            let frameHeight: CGFloat = {
                guard helperCardHeight > 0 else {
                    return nominalFrameHeight
                }
                let heightLimit = availableHeight - 32
                if heightLimit >= minFrameHeight {
                    return min(nominalFrameHeight, heightLimit)
                }
                return min(nominalFrameHeight, availableHeight)
            }()
            let frameScale = nominalFrameHeight > 0 ? frameHeight / nominalFrameHeight : 1
            let actualFrameWidth = frameWidth * frameScale
            let frameCenterY: CGFloat = {
                guard helperCardHeight > 0 else {
                    return proxy.size.height / 2
                }
                let freeHeight = max(0, availableHeight - frameHeight)
                let centeredTop = (availableHeight - frameHeight) / 2
                let top = freeHeight >= minTop
                    ? min(max(centeredTop, minTop), freeHeight)
                    : freeHeight
                return top + frameHeight / 2
            }()
            let frameRect = CGRect(
                x: (proxy.size.width - actualFrameWidth) / 2,
                y: frameCenterY - frameHeight / 2,
                width: actualFrameWidth,
                height: frameHeight
            )

            ZStack(alignment: .top) {
                Path { path in
                    path.addRect(CGRect(
                        x: -insets.leading,
                        y: -insets.top,
                        width: proxy.size.width + insets.leading + insets.trailing,
                        height: proxy.size.height + insets.top + insets.bottom
                    ))
                    path.addRoundedRect(in: frameRect, cornerSize: CGSize(width: 28, height: 28))
                }
                .fill(Color.black.opacity(0.54), style: FillStyle(eoFill: true))

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.9), lineWidth: 3)
                    .frame(width: actualFrameWidth, height: frameHeight)
                    .position(x: proxy.size.width / 2, y: frameCenterY)

                if !chainEntries.isEmpty {
                    ChainScanResultsOverlay(
                        entries: chainEntries,
                        onEntrySelected: onChainEntrySelected,
                        onRetry: onChainRetry,
                        onClear: onChainClear,
                        onFinish: { chainScanningEnabled = false }
                    )
                    .frame(maxWidth: .infinity, alignment: .top)
                    .padding(.top, 24)
                    .padding(.horizontal, 20)
                }

                VStack {
                    Spacer()

                    if showingDetectionConfirmation {
                        DetectionConfirmationView()
                            .padding(.bottom, 24)
                    }

                    ScrollView(.vertical, showsIndicators: true) {
                        HelperCardView(
                            onManualEntry: onManualEntry,
                            onPhotoAnalysis: onPhotoAnalysis,
                            onDishPhoto: onDishPhoto,
                            chainScanningEnabled: $chainScanningEnabled,
                            cameraReady: cameraReady,
                            hasTorch: hasTorch,
                            torchOn: $torchOn,
                            zoomFactor: $zoomFactor,
                            zoomDeviceMin: zoomDeviceMin,
                            zoomDeviceMax: zoomDeviceMax
                        )
                        .background(
                            GeometryReader { contentProxy in
                                Color.clear.preference(
                                    key: ScannerHelperCardContentHeightKey.self,
                                    value: contentProxy.size.height
                                )
                            }
                        )
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(
                        height: helperCardContentHeight > 0
                            ? min(helperCardContentHeight, maxCardHeight)
                            : nil
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 20)
                    .background(
                        GeometryReader { cardProxy in
                            Color.clear.preference(
                                key: ScannerHelperCardHeightKey.self,
                                value: cardProxy.size.height
                            )
                        }
                    )
                }
            }
            .onPreferenceChange(ScannerHelperCardHeightKey.self) {
                helperCardHeight = $0
            }
            .onPreferenceChange(ScannerHelperCardContentHeightKey.self) {
                helperCardContentHeight = $0
            }
        }
    }
}

private struct ScannerHelperCardContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ScannerHelperCardHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ChainScanSummaryView: View {
    @AppStorage(ScannerPreferences.alternativesEnabledKey) private var alternativesEnabled = true
    let entries: [ChainScanEntry]
    let onEntrySelected: (String) -> Void
    let onRetry: (String) -> Void
    let onDone: () -> Void

    var body: some View {
        let summary = summarizeChainScan(entries)
        VStack {
            List {
                Section {
                    Text(LF("scanner_chain_summary", summary.vegan, summary.notVegan, summary.maybe, summary.unknown))
                } header: {
                    Text(LF("scanner_chain_completed", summary.total, entries.count))
                }
                products(entries.filter(\.needsReview), title: L("scanner_chain_review"))
                products(entries.filter(\.needsAlternatives), title: alternativesEnabled ? L("scanner_chain_alternatives") : L("filter_verdict_not_vegan"))
                ForEach(entries.filter { $0.state != .done }) { entry in
                    HStack {
                        Text(entry.barcode)
                        Spacer()
                        if entry.state == .loading {
                            ProgressView(L("scanner_chain_loading"))
                        } else {
                            Button(L("scanner_chain_retry")) { onRetry(entry.barcode) }
                        }
                    }
                }
            }
            Button(L("done"), action: onDone)
                .buttonStyle(.borderedProminent)
                .padding(.bottom)
        }
    }

    @ViewBuilder
    private func products(_ items: [ChainScanEntry], title: String) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { entry in
                    Button {
                        onEntrySelected(entry.barcode)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(entry.productName ?? entry.barcode)
                                Text(verdictLabel(for: entry.verdict ?? .unknown))
                                    .foregroundStyle(.secondary)
                                    .appFont(.caption)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                    }
                }
            }
        }
    }
}

private struct ChainScanResultsOverlay: View {
    let entries: [ChainScanEntry]
    let onEntrySelected: (String) -> Void
    let onRetry: (String) -> Void
    let onClear: () -> Void
    let onFinish: () -> Void
    @AppStorage(AccessibilityPreferences.colorblindPaletteKey) private var colorblindSafePalette = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L("scanner_chain_title"))
                    .appFont(.headline, weight: .semibold)
                Spacer()
                Button(L("scanner_chain_clear"), action: onClear)
                    .appFont(.caption, weight: .semibold)
                Button(L("scanner_chain_finish"), action: onFinish)
                    .appFont(.caption, weight: .semibold)
                    .buttonStyle(.borderedProminent)
            }
            .foregroundStyle(.primary)

            let summary = summarizeChainScan(entries)
            if summary.total > 0 {
                Text(LF("scanner_chain_summary", summary.vegan, summary.notVegan, summary.maybe, summary.unknown))
                    .appFont(.caption)
                    .foregroundStyle(.secondary)
            }

            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 8) {
                    ForEach(entries.prefix(ChainScanSession.maxVisibleEntries)) { entry in
                        HStack(spacing: 10) {
                            Button {
                                onEntrySelected(entry.barcode)
                            } label: {
                                HStack(spacing: 10) {
                                    Group {
                                        switch entry.state {
                                        case .loading:
                                            ProgressView()
                                        case .done:
                                            let status = entry.verdict ?? .unknown
                                            Image(systemName: verdictSymbol(for: status))
                                                .foregroundStyle(veganVerdictColor(for: status, colorblindSafe: colorblindSafePalette))
                                                .accessibilityLabel(verdictLabel(for: status))
                                        case .error:
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .foregroundStyle(.orange)
                                        }
                                    }
                                    .frame(width: 18, height: 18)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.productName ?? entry.barcode)
                                            .appFont(.subheadline, weight: .semibold)
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        if entry.state == .error {
                                            Text(L("scanner_chain_error"))
                                                .appFont(.caption)
                                                .foregroundStyle(.secondary)
                                        } else if entry.state == .loading {
                                            Text(L("scanner_chain_loading"))
                                                .appFont(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer(minLength: 4)

                                    if entry.state != .error {
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .buttonStyle(.plain)

                            if entry.state == .error {
                                Button(L("scanner_chain_retry")) {
                                    onRetry(entry.barcode)
                                }
                                .appFont(.caption, weight: .semibold)
                                .buttonStyle(.borderless)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
            .frame(maxHeight: 170)
        }
        .padding(12)
        .frame(maxHeight: 220)
        .frame(maxWidth: 720)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
    }
}

private struct HelperCardView: View {
    let onManualEntry: () -> Void
    let onPhotoAnalysis: () -> Void
    let onDishPhoto: () -> Void
    @Binding var chainScanningEnabled: Bool
    let cameraReady: Bool
    let hasTorch: Bool
    @Binding var torchOn: Bool
    @Binding var zoomFactor: CGFloat
    let zoomDeviceMin: CGFloat
    let zoomDeviceMax: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("scan_instruction"))
                .appFont(.headline, weight: .semibold)

            Toggle(L("scanner_chain_title"), isOn: $chainScanningEnabled)
                .tint(Color("AccentColor"))

            if cameraReady {
                HStack(spacing: 10) {
                    if hasTorch {
                        Button {
                            torchOn.toggle()
                        } label: {
                            Image(systemName: torchOn ? "bolt.fill" : "bolt.slash.fill")
                                .frame(width: 30, height: 30)
                        }
                        .accessibilityLabel(
                            Text(L(torchOn ? "scanner_flash_off" : "scanner_flash_on"))
                        )
                    }

                    Slider(
                        value: $zoomFactor,
                        in: zoomDeviceMin...max(zoomDeviceMax, zoomDeviceMin)
                    )
                    .disabled(zoomDeviceMax <= zoomDeviceMin)
                    .accessibilityLabel(Text(L("scanner_zoom")))
                }
            }

            Button {
                onManualEntry()
            } label: {
                Label(L("manual_barcode_entry"), systemImage: "keyboard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(Color("AccentColor"))
            .padding(.top, 8)

            Button {
                onPhotoAnalysis()
            } label: {
                Label(L("photo_ingredients_action"), systemImage: "text.viewfinder")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                onDishPhoto()
            } label: {
                Label(L("dish_photo_action"), systemImage: "fork.knife")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.14), lineWidth: 1)
        )
    }
}

private struct DetectionConfirmationView: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .appFont(.title3, weight: .semibold)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("scanner_confirmation"))
                    .appFont(.headline, weight: .semibold)
                Text(L("scanner_confirmation_subtitle"))
                    .appFont(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 6)
    }
}

private struct CameraPermissionView: View {
    let status: AVAuthorizationStatus
    let isRequestingAccess: Bool
    let onRequestAccess: () -> Void
    let onOpenSettings: () -> Void
    let onManualEntry: () -> Void
    let onPhotoAnalysis: () -> Void
    let onDishPhoto: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 18) {
                Image(systemName: "camera.viewfinder")
                    .appIconFont(size: 48, weight: .semibold)
                    .foregroundStyle(Color.green)

                Text(L("permission_title"))
                    .appFont(.title2, weight: .bold)
                    .multilineTextAlignment(.center)

                Text(statusMessage)
                    .appFont(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                if status == .notDetermined {
                    Button {
                        onRequestAccess()
                    } label: {
                        Label(isRequestingAccess ? L("permission_requesting") : L("permission_grant"), systemImage: "camera.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color("AccentColor"))
                    .disabled(isRequestingAccess)

                    Button {
                        onManualEntry()
                    } label: {
                        Label(L("manual_barcode_entry"), systemImage: "keyboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        onPhotoAnalysis()
                    } label: {
                        Label(L("photo_ingredients_action"), systemImage: "text.viewfinder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        onDishPhoto()
                    } label: {
                        Label(L("dish_photo_action"), systemImage: "fork.knife")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        onOpenSettings()
                    } label: {
                        Label(L("permission_settings"), systemImage: "gearshape")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color("AccentColor"))

                    Button {
                        onManualEntry()
                    } label: {
                        Label(L("manual_barcode_entry"), systemImage: "keyboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        onPhotoAnalysis()
                    } label: {
                        Label(L("photo_ingredients_action"), systemImage: "text.viewfinder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        onDishPhoto()
                    } label: {
                        Label(L("dish_photo_action"), systemImage: "fork.knife")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.10), lineWidth: 1)
            )

            Spacer()
        }
        .padding(24)
    }

    private var statusMessage: String {
        switch status {
        case .notDetermined:
            return L("permission_message")
        case .denied:
            return L("permission_denied_message")
        case .restricted:
            return L("permission_restricted_message")
        case .authorized:
            return ""
        @unknown default:
            return L("permission_unknown_message")
        }
    }
}

private struct ManualBarcodeEntrySheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var barcode = ""
    @State private var errorMessage: String?

    let onSubmit: (String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section(L("manual_barcode_hint")) {
                    TextField("", text: $barcode, prompt: Text(L("manual_barcode_field_label")))
                        .keyboardType(.numberPad)
                        .textContentType(.none)
                        .textInputAutocapitalization(.never)
                        .onChange(of: barcode) { _, newValue in
                            let filtered = newValue.filter { $0.isNumber }
                            if filtered != newValue {
                                barcode = filtered
                            }
                        }
                    if let errorMessage {
                        Text(errorMessage)
                            .appFont(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(L("manual_barcode_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("manual_barcode_cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("manual_barcode_submit")) {
                        submit()
                    }
                }
            }
        }
    }

    private func submit() {
        let value = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isPlausibleBarcode(value) else {
            errorMessage = L("manual_barcode_invalid")
            return
        }
        errorMessage = nil
        dismiss()
        onSubmit(value)
    }
}

private func isPlausibleBarcode(_ value: String) -> Bool {
    guard (8...14).contains(value.count) else { return false }
    return value.allSatisfy { $0.isNumber }
}

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AccessibilityPreferences.colorblindPaletteKey) private var colorblindSafePalette = false

    let onDismiss: () -> Void

    @State private var page = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image("portada_\(EmptyStateMascots.onboarding)")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .accessibilityLabel(L("portada_image_description"))

                    if page == 0 {
                        Text(L("onboarding_title"))
                            .appFont(.title, weight: .bold)
                        Text(L("onboarding_message"))
                            .appFont(.body)
                            .foregroundStyle(.secondary)
                    } else if page == 1 {
                        Text(L("onboarding_verdicts_title"))
                            .appFont(.title, weight: .bold)
                        VStack(alignment: .leading, spacing: 10) {
                            OnboardingLegendRow(
                                color: veganVerdictColor(for: .vegan, colorblindSafe: colorblindSafePalette),
                                text: L("vegan_verdict_vegan")
                            )
                            OnboardingLegendRow(
                                color: veganVerdictColor(for: .notVegan, colorblindSafe: colorblindSafePalette),
                                text: L("vegan_verdict_not_vegan")
                            )
                            OnboardingLegendRow(
                                color: veganVerdictColor(for: .maybe, colorblindSafe: colorblindSafePalette),
                                text: L("vegan_verdict_maybe")
                            )
                            OnboardingLegendRow(
                                color: veganVerdictColor(for: .unknown, colorblindSafe: colorblindSafePalette),
                                text: L("vegan_verdict_unknown")
                            )
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    } else {
                        Text(L("onboarding_features_title"))
                            .appFont(.title, weight: .bold)
                        VStack(alignment: .leading, spacing: 10) {
                            Text(L("onboarding_features_compare"))
                            Text(L("onboarding_features_contribute"))
                            Text(L("onboarding_features_dish_photo"))
                        }
                        .appFont(.body)
                        .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(index == page ? Color("AccentColor") : Color(.tertiaryLabel))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)

                    Button {
                        if page < 2 {
                            page += 1
                        } else {
                            dismissAndMarkSeen()
                        }
                    } label: {
                        Text(page < 2 ? L("onboarding_next") : L("onboarding_dismiss"))
                            .frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("onboarding-next")
                    .buttonStyle(.borderedProminent)
                    .tint(Color("AccentColor"))

                    if page < 2 {
                        Button(L("onboarding_skip")) {
                            dismissAndMarkSeen()
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("onboarding-dismiss")
                    }
                }
                .padding()
            }
            .navigationTitle(L("app_name"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

        private func dismissAndMarkSeen() {
        onDismiss()
        dismiss()
    }
}

private struct OnboardingLegendRow: View {
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 14, height: 14)
            Text(text)
                .appFont(.subheadline, weight: .semibold)
        }
    }
}

struct ResultView: View {
    @AppStorage(ScannerPreferences.simpleResultsKey) private var simpleResults = false
    @AppStorage(ScannerPreferences.alternativesEnabledKey) private var alternativesEnabled = true
    let barcode: String
    let onPhotoAnalysis: () -> Void
    let onContribute: (String, Product?, ProductSource?) -> Void
    let onSelectBarcode: (String) -> Void
    let onBack: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var favoriteProducts: [FavoriteProduct]
    @Query private var shoppingListItems: [ShoppingListItem]
    @AppStorage(AllergenPreferences.selectedKeysKey) private var selectedAllergenStorage = ""
    @AppStorage(AllergenPreferences.strictModeKey) private var strictMode = false
    @AppStorage(WatchlistPreferences.additivesKey) private var watchedAdditivesStorage = ""
    @AppStorage(WatchlistPreferences.ingredientKeywordsKey) private var watchedKeywordsStorage = ""
    @State private var loadState: LoadState = .loading()
    @State private var fetchTask: Task<Void, Never>?
    @State private var retrySeed = UUID()
    @State private var ingredientsExpanded = false
    @State private var selectedAdditive: AdditiveEntry?
    @State private var selectedScoreInfo: ScoreExplanation?
    @State private var alternativesState: AlternativesState = .idle
    @State private var lookupChange: LookupChange?
    @State private var showingShareSheet = false
    @State private var shareTextForPresentation: String?
    @State private var shareImageForPresentation: UIImage?

    private let service = OpenFactsService()

    init(
        barcode: String,
        onPhotoAnalysis: @escaping () -> Void,
        onContribute: @escaping (String, Product?, ProductSource?) -> Void,
        onSelectBarcode: @escaping (String) -> Void,
        onBack: @escaping () -> Void
    ) {
        self.barcode = barcode
        self.onPhotoAnalysis = onPhotoAnalysis
        self.onContribute = onContribute
        self.onSelectBarcode = onSelectBarcode
        self.onBack = onBack
        _favoriteProducts = Query(filter: #Predicate<FavoriteProduct> { favorite in
            favorite.barcode == barcode
        })
        _shoppingListItems = Query(filter: #Predicate<ShoppingListItem> { item in
            item.barcode == barcode
        })
    }

    private var selectedAllergenKeys: Set<String> {
        AllergenPreferences.decodeSelectedKeys(selectedAllergenStorage)
    }

    private var favoriteProduct: FavoriteProduct? {
        favoriteProducts.first
    }

    private var isFavorite: Bool {
        favoriteProduct != nil
    }

    var body: some View {
        content
            .navigationTitle(L("result_title"))
            .navigationBarTitleDisplayMode(.inline)
            .task(id: retrySeed) {
                let task = Task { @MainActor in
                    await loadProduct()
                }
                fetchTask = task
                await task.value
            }
            .onDisappear {
                fetchTask?.cancel()
            }
            .toolbar {
                if case .success = loadState {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            toggleFavorite()
                        } label: {
                            Image(systemName: isFavorite ? "star.fill" : "star")
                        }
                        .accessibilityLabel(isFavorite ? L("favorite_remove_action") : L("favorite_add_action"))
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            toggleShoppingList()
                        } label: {
                            Image(systemName: shoppingListItems.isEmpty ? "cart.badge.plus" : "cart.fill")
                        }
                        .accessibilityLabel(
                            shoppingListItems.isEmpty ? L("shopping_list_add_action") : L("shopping_list_remove_action")
                        )
                        .accessibilityIdentifier("shopping-list-toggle")
                    }
                }
                if let shareText {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            prepareShare(text: shareText)
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel(L("share_action"))
                    }
                }
            }
            .sheet(item: $selectedAdditive) { additive in
                AdditiveInfoSheet(additive: additive)
            }
            .sheet(item: $selectedScoreInfo) { explanation in
                ScoreInfoSheet(explanation: explanation)
            }
            .sheet(isPresented: $showingShareSheet, onDismiss: {
                shareTextForPresentation = nil
                shareImageForPresentation = nil
            }) {
                ShareSheet(
                    items: [shareTextForPresentation, shareImageForPresentation].compactMap { $0 }
                )
            }
    }

    @ViewBuilder
    private var content: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            switch loadState {
            case .loading(let progress):
                LoadingStateView(
                    progress: progress,
                    onCancel: {
                        fetchTask?.cancel()
                        loadState = .cancelled
                    }
                )
            case .cancelled:
                EmptyResultStateView(
                    icon: "xmark.circle",
                    title: L("result_cancelled_title"),
                    message: L("result_cancelled_message"),
                    primaryActionTitle: L("retry"),
                    primaryAction: { retrySeed = UUID() },
                    secondaryActionTitle: L("back"),
                    secondaryAction: onBack
                )
            case .notFound(let consultedSources):
                ScrollView {
                    EmptyResultStateView(
                        icon: "magnifyingglass",
                        title: L("result_not_found_title"),
                        message: consultedSourcesMessage(consultedSources),
                        primaryActionTitle: L("photo_ingredients_action"),
                        primaryAction: onPhotoAnalysis,
                        secondaryActionTitle: L("contribute_product_action"),
                        secondaryAction: { onContribute(barcode, nil, .openFoodFacts) }
                    )
                    Button(L("retry")) { retrySeed = UUID() }
                    Button(L("back"), action: onBack)
                        .padding()
                }
            case .networkError(let message):
                ErrorStateView(
                    icon: "wifi.exclamationmark",
                    title: L("network_error_title"),
                    message: message,
                    actionTitle: L("retry"),
                    action: { retrySeed = UUID() }
                )
            case .success(let product, let source, let fromCache, let cachedAt):
                let allergenItems = buildAllergenDisplayItems(tags: product.allergensTags ?? [])
                let allergenMatches = buildProfileAllergenMatches(
                    product: product,
                    selectedKeys: selectedAllergenKeys,
                    strictMode: strictMode
                )
                let watchMatches = watchlistMatches(
                    product: product,
                    watchedAdditives: WatchlistPreferences.decode(watchedAdditivesStorage),
                    watchedKeywords: WatchlistPreferences.decode(watchedKeywordsStorage)
                )
                let veganAnalysis = analyzeVegan(product)
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            VeganBannerView(
                                analysis: veganAnalysis,
                                source: source,
                                fromCache: fromCache,
                                cachedAt: cachedAt,
                                onReportWrongVerdict: {
                                    prepareWrongVerdictReport(product: product, analysis: veganAnalysis)
                                },
                                onShowIngredients: veganAnalysis.hasIngredientData ? {
                                    ingredientsExpanded = true
                                    withAnimation { proxy.scrollTo("result-ingredients", anchor: .top) }
                                } : nil
                            )

                            ProductHeaderCard(product: product, barcode: barcode)
                            if !allergenMatches.isEmpty {
                                AllergenWarningCard(matches: allergenMatches)
                            }
                            if !watchMatches.isEmpty {
                                WatchlistWarningCard(matches: watchMatches)
                            }
                            if let lookupChange, lookupChange.after.check.barcode == barcode {
                                LookupChangeNotice(change: lookupChange)
                            }
                            if veganAnalysis.status == .unknown || !veganAnalysis.hasIngredientData {
                                Button(action: onPhotoAnalysis) {
                                    Label(L("photo_ingredients_action"), systemImage: "camera")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            if alternativesEnabled {
                                if case .success(let alternatives) = alternativesState, !alternatives.isEmpty {
                                    AlternativesSection(products: alternatives, onSelectBarcode: onSelectBarcode, collapsible: simpleResults)
                                } else if !simpleResults, case .loading = alternativesState {
                                    AlternativesLoadingSection()
                                }
                            }
                            if veganAnalysis.hasIngredientData {
                                IngredientsCard(product: product, watchedKeywords: watchMatches.ingredientKeywords,
                                                expanded: $ingredientsExpanded)
                                    .id("result-ingredients")
                            }
                            if !simpleResults {
                                AdditivesCard(
                                    product: product,
                                    highlightedCodes: Set(watchMatches.additives),
                                    onAdditiveTap: { selectedAdditive = $0 }
                                )
                            }
                            AllergensCard(
                                title: L("allergens_title"),
                                values: allergenItems,
                                traces: buildAllergenDisplayItems(tags: product.tracesTags ?? []),
                                highlightedKeys: Set(allergenMatches.compactMap(\.key))
                            )
                            if !simpleResults {
                                nutritionDetails(product)
                            }
                            productActions(product, source: source, needsData: !veganAnalysis.hasIngredientData)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 16)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func nutritionDetails(_ product: Product) -> some View {
        PalmOilCard(tags: product.ingredientsAnalysisTags)
        ScoresCard(product: product, onScoreTap: { selectedScoreInfo = $0 })
        if let facts = product.nutritionFacts {
            SimpleSectionCard(
                title: L(facts.basis == .prepared ? "nutrition_title_prepared" : "nutrition_title"),
                collapsible: true
            ) {
                NutritionGrid(product: product, facts: facts)
                if let distribution = MacroDistribution(facts: facts) {
                    Text(L("macro_distribution_title"))
                        .appFont(.headline, weight: .semibold)
                    MacroDistributionView(distribution: distribution)
                }
            }
        }
    }

    private func productActions(_ product: Product, source: ProductSource, needsData: Bool) -> some View {
        VStack(spacing: 12) {
            if needsData {
                Text(L("contribution_guide_hint"))
                    .appFont(.caption)
                    .foregroundStyle(.secondary)
            }
            Button { onContribute(barcode, product, source) } label: {
                Label(L("contribute_product_action"), systemImage: "square.and.pencil")
            }
            .buttonStyle(.bordered)
            Button { openProductOnOpenFoodFacts() } label: {
                Label(L("view_in_open_food_facts"), systemImage: "safari")
                    .appFont(.footnote)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @MainActor
    private func loadProduct() async {
        guard !Task.isCancelled else { return }
        lookupChange = nil
        loadState = .loading()
        alternativesState = .idle
        let result = await service.fetchProduct(
            barcode: barcode,
            onProgress: { progress in
                guard !Task.isCancelled else { return }
                loadState = .loading(progress)
            }
        )
        guard !Task.isCancelled else { return }
        switch result {
        case .success(let fetched):
            if fetched.incompleteLookup, let cached = loadCachedProduct(), cached.product.hasVeganData {
                let analysis = analyzeVegan(cached.product)
                saveToHistory(product: cached.product, source: cached.source, verdict: analysis.status)
                loadState = .success(cached.product, cached.source, true, cached.cachedAt)
                await loadAlternatives(for: cached.product, source: cached.source)
                return
            }
            let analysis = analyzeVegan(fetched.product)
            lookupChange = saveScanRecord(
                barcode: barcode,
                product: fetched.product,
                source: fetched.source,
                verdict: analysis.status,
                in: modelContext,
                completeLookup: fetched.incompleteLookup ? nil : analysis
            )
            saveToCache(product: fetched.product, source: fetched.source)
            loadState = .success(fetched.product, fetched.source, false, nil)
            if UIAccessibility.isVoiceOverRunning {
                UIAccessibility.post(
                    notification: .announcement,
                    argument: verdictAnnouncement(for: fetched.product)
                )
            }
            await loadAlternatives(for: fetched.product, source: fetched.source)
        case .notFound(let consultedSources):
            loadState = .notFound(consultedSources)
        case .error(let message):
            if let cached = loadCachedProduct() {
                let analysis = analyzeVegan(cached.product)
                saveToHistory(product: cached.product, source: cached.source, verdict: analysis.status)
                loadState = .success(cached.product, cached.source, true, cached.cachedAt)
                await loadAlternatives(for: cached.product, source: cached.source)
            } else {
                loadState = .networkError(message)
            }
        }
    }

    private func loadAlternatives(for product: Product, source: ProductSource) async {
        guard alternativesEnabled else { return }
        let analysis = analyzeVegan(product)
        guard analysis.status != .vegan,
              let categoryTag = mostSpecificCategoryTag(product.categoriesTags) else {
            alternativesState = .unavailable
            return
        }

        alternativesState = .loading
        let alternatives = await service.fetchVeganAlternatives(
            categoryTag: categoryTag,
            source: source,
            excludingBarcode: barcode
        )
        alternativesState = alternatives.isEmpty ? .unavailable : .success(alternatives)
    }

    @MainActor
    private func saveToHistory(product: Product, source: ProductSource, verdict: VeganStatus?) {
        saveScanRecord(
            barcode: barcode,
            product: product,
            source: source,
            verdict: verdict,
            in: modelContext
        )
    }

    @MainActor
    private func saveToCache(product: Product, source: ProductSource) {
        storeCachedProduct(product, source: source, barcode: barcode, in: modelContext)
    }

    private func loadCachedProduct() -> (product: Product, source: ProductSource, cachedAt: Date)? {
        do {
            let descriptor = FetchDescriptor<CachedProduct>(predicate: #Predicate { $0.barcode == barcode })
            guard let cached = try modelContext.fetch(descriptor).first else {
                return nil
            }
            let product = try JSONDecoder().decode(Product.self, from: cached.productData)
            let source = ProductSource(rawValue: cached.sourceName) ?? .openFoodFacts
            return (product, source, cached.cachedAt)
        } catch {
            print("No se pudo cargar la caché: \(error)")
            return nil
        }
    }

    private func cleanTags(_ tags: [String]?) -> String {
        let cleaned = (tags ?? []).compactMap(cleanFoodFactsLabel)
        return cleaned.isEmpty ? L("not_available") : cleaned.joined(separator: ", ")
    }

    private func openProductOnOpenFoodFacts() {
        guard let url = URL(string: "https://world.openfoodfacts.org/product/\(barcode)") else {
            return
        }
        UIApplication.shared.open(url)
    }

    private func openAddProductOnOpenFoodFacts() {
        guard let url = URL(string: "https://world.openfoodfacts.org/cgi/product.pl?type=add&code=\(barcode)") else {
            return
        }
        UIApplication.shared.open(url)
    }

    @MainActor
    private func toggleShoppingList() {
        guard case .success(let product, _, _, _) = loadState else {
            return
        }

        do {
            if shoppingListItems.isEmpty {
                modelContext.insert(ShoppingListItem(
                    barcode: barcode,
                    productName: product.productName,
                    brand: product.brands,
                    imageURL: product.imageUrl,
                    verdict: analyzeVegan(product).status.persistedValue
                ))
            } else {
                shoppingListItems.forEach { modelContext.delete($0) }
            }
            try modelContext.save()
        } catch {
            print("No se pudo actualizar la lista de la compra: \(error)")
        }
    }

    @MainActor
    private func toggleFavorite() {
        guard case .success(let product, let source, _, _) = loadState else {
            return
        }

        do {
            if let favoriteProduct {
                modelContext.delete(favoriteProduct)
            } else {
                let analysis = analyzeVegan(product)
                modelContext.insert(FavoriteProduct(
                    barcode: barcode,
                    productName: product.productName,
                    brand: product.brands,
                    imageURL: product.imageUrl,
                    addedAt: Date(),
                    verdict: analysis.status.persistedValue,
                    category: categoryFor(source: source, categoriesTags: product.categoriesTags).rawValue
                ))
            }
            try modelContext.save()
        } catch {
            print("No se pudo actualizar favoritos: \(error)")
        }
    }

    private var shareText: String? {
        guard case .success(let product, let source, _, _) = loadState else {
            return nil
        }
        return buildShareText(product: product, source: source)
    }

    private func buildShareText(product: Product, source: ProductSource) -> String {
        let title = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let shareTitle = (title?.isEmpty == false ? title : nil) ?? barcode
        let verdict = shareVerdictLabel(for: analyzeVegan(product).status)
        return String(format: L("share_result_template"), shareTitle, verdict)
    }

    @MainActor
    private func prepareWrongVerdictReport(product: Product, analysis: VeganAnalysis) {
        let title = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let report = wrongVerdictReportText(
            productName: (title?.isEmpty == false ? title : nil) ?? barcode,
            barcode: barcode,
            verdict: shareVerdictLabel(for: analysis.status),
            reason: veganReasonText(analysis.reason),
            ingredients: product.ingredientsText
        )
        let presentShareSheet = {
            shareTextForPresentation = report
            shareImageForPresentation = nil
            showingShareSheet = true
        }
        guard let url = wrongVerdictMailURL(subject: L("report_wrong_verdict_subject"), body: report) else {
            presentShareSheet()
            return
        }
        UIApplication.shared.open(url) { opened in
            if !opened {
                Task { @MainActor in presentShareSheet() }
            }
        }
    }

    @MainActor
    private func prepareShare(text: String) {
        shareTextForPresentation = text
        shareImageForPresentation = nil
        guard case .success(let product, let source, _, _) = loadState else {
            showingShareSheet = true
            return
        }
        var content = VerdictShareCardContent(
            product: product,
            barcode: barcode,
            source: source,
            analysis: analyzeVegan(product),
            colorblindSafe: UserDefaults.standard.bool(forKey: AccessibilityPreferences.colorblindPaletteKey)
        )
        Task { @MainActor in
            content.productImage = await loadShareProductImage(from: product.imageUrl)
            shareImageForPresentation = renderVerdictShareCard(content)
            showingShareSheet = true
        }
    }

    private func consultedSourcesMessage(_ consultedSources: [ProductSource]) -> String {

        var seen = Set<String>()
        let names = consultedSources
            .map(\.displayName)
            .filter { seen.insert($0).inserted }

        guard !names.isEmpty else {
            return L("product_not_found")
        }
        return LF("product_not_found_sources", names.joined(separator: ", "))
    }
}

enum LoadState {
    case loading(FetchProgress = .querying(.openFoodFacts))
    case cancelled
    case notFound([ProductSource])
    case networkError(String)
    case success(Product, ProductSource, Bool, Date?)
}

private enum AlternativesState {
    case idle
    case loading
    case success([OpenFoodFactsSearchProduct])
    case unavailable
}

private struct AlternativesSection: View {
    let products: [OpenFoodFactsSearchProduct]
    let onSelectBarcode: (String) -> Void
    let collapsible: Bool

    var body: some View {
        SimpleSectionCard(title: L("alternatives_title"), collapsible: collapsible) {
            VStack(spacing: 10) {
                ForEach(products.indices, id: \.self) { index in
                    let product = products[index]
                    if let code = product.code {
                        Button {
                            onSelectBarcode(code)
                        } label: {
                            HStack(spacing: 12) {
                                AlternativeThumbnail(imageURL: product.imageUrl)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(product.productName ?? L("alternative_unknown_product"))
                                        .appFont(.subheadline, weight: .semibold)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    if let brand = product.brands, !brand.isEmpty {
                                        Text(brand)
                                            .appFont(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct AlternativesLoadingSection: View {
    var body: some View {
        SimpleSectionCard(title: L("alternatives_title")) {
            HStack(spacing: 10) {
                ProgressView()
                Text(L("alternatives_loading"))
                    .appFont(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct AlternativeThumbnail: View {
    let imageURL: String?

    var body: some View {
        Group {
            if let imageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: 58, height: 58)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "leaf")
                    .foregroundStyle(.secondary)
            }
    }
}

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ScanRecord.timestamp, order: .reverse) private var records: [ScanRecord]
    @State private var query = ""
    @State private var sortOrder: ListSortOrder = .mostRecent
    @State private var selectedVerdicts: Set<VeganStatus> = []
    @State private var selectedCategories: Set<ProductCategory> = []
    @State private var showingClearConfirmation = false
    @State private var pendingUndo: DeletedScanSnapshot?
    @State private var pendingUndoID: UUID?
    @State private var compareMode = false
    @State private var compareSelection: Set<String> = []
    @State private var showingCompare = false

    let onSelectBarcode: (String) -> Void
    let onScanProduct: () -> Void

    private var displayedRecords: [ScanRecord] {
        filterAndSortItems(
            records,
            query: query,
            sortOrder: sortOrder,
            selectedVerdicts: selectedVerdicts,
            selectedCategories: selectedCategories,
            productName: { $0.productName },
            brand: { $0.brand },
            barcode: { $0.barcode },
            timestamp: { $0.timestamp },
            verdict: { VeganStatus(persisted: $0.verdict) },
            category: { $0.category.persistedProductCategory() }
        )
    }

    private var availableCategories: [ProductCategory] {
        ProductCategory.allCases.filter { category in
            records.contains { $0.category.persistedProductCategory() == category }
        }
    }

    var body: some View {
        List {
            if !records.isEmpty {
                Section {
                    ListFilterControls(
                        selectedVerdicts: $selectedVerdicts,
                        selectedCategories: $selectedCategories,
                        availableCategories: availableCategories
                    )
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                    Text(
                        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                            selectedVerdicts.isEmpty &&
                            selectedCategories.isEmpty
                            ? LF("history_count_label", records.count, maxHistoryEntries)
                            : LF("history_count_filtered_label", displayedRecords.count, records.count)
                    )
                        .appFont(.caption)
                        .foregroundStyle(.secondary)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
                }
            }
            if records.isEmpty {
                EmptyStateView(
                    icon: "clock.arrow.circlepath",
                    title: L("history_empty_title"),
                    message: L("history_empty_message"),
                    action: onScanProduct,
                    mascot: EmptyStateMascots.history
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else if displayedRecords.isEmpty {
                EmptyStateView(
                    icon: "clock.arrow.circlepath",
                    title: L("history_empty_title"),
                    message: L("history_no_matches"),
                    action: nil,
                    mascot: EmptyStateMascots.history
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else {
                ForEach(displayedRecords, id: \.barcode) { record in
                    Button {
                        if compareMode {
                            if compareSelection.contains(record.barcode) {
                                compareSelection.remove(record.barcode)
                            } else if compareSelection.count < 3 {
                                compareSelection.insert(record.barcode)
                            }
                        } else {
                            onSelectBarcode(record.barcode)
                        }
                    } label: {
                        HistoryRow(record: record)
                            .overlay(alignment: .topTrailing) {
                                if compareMode {
                                    Image(
                                        systemName: compareSelection.contains(record.barcode)
                                            ? "checkmark.circle.fill" : "circle"
                                    )
                                    .foregroundStyle(Color("AccentColor"))
                                    .padding(8)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            delete(record)
                        } label: {
                            Label(L("delete_action"), systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $query, prompt: L("history_search_hint"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    StatsScreen()
                } label: {
                    Label(L("stats_action"), systemImage: "chart.bar")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                sortMenu
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    compareMode.toggle()
                    compareSelection = []
                } label: {
                    Image(systemName: compareMode ? "checklist.checked" : "checklist")
                }
                .disabled(records.isEmpty)
                .accessibilityLabel(
                    compareMode ? L("compare_mode_off") : L("compare_mode_on")
                )
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showingClearConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .disabled(records.isEmpty)
                .accessibilityLabel(L("clear_history"))
            }
        }
        .confirmationDialog(
            L("clear_history_confirmation_title"),
            isPresented: $showingClearConfirmation,
            titleVisibility: .visible
        ) {
            Button(L("clear_history"), role: .destructive) {
                clearHistory()
            }
            Button(L("cancel"), role: .cancel) {}
        } message: {
            Text(L("clear_history_confirmation_message"))
        }
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L("history_title"))
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if compareMode {
                Button {
                    showingCompare = true
                } label: {
                    Text(LF("compare_launch", compareSelection.count))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color("AccentColor"))
                .disabled(!(2...3).contains(compareSelection.count))
                .padding()
            } else if pendingUndo != nil {
                UndoBanner(
                    message: L("item_deleted_message"),
                    actionLabel: L("undo_action"),
                    onUndo: restorePendingScan
                )
            }
        }
        .sheet(isPresented: $showingCompare) {
            CompareView(
                records: compareSelection
                    .compactMap { code in records.first { $0.barcode == code } },
                onSelectBarcode: onSelectBarcode
            )
        }
        .task(id: pendingUndoID) {
            guard pendingUndoID != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            pendingUndo = nil
            pendingUndoID = nil
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker(L("sort_action"), selection: $sortOrder) {
                Text(L("sort_most_recent")).tag(ListSortOrder.mostRecent)
                Text(L("sort_name_az")).tag(ListSortOrder.nameAscending)
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
        }
        .accessibilityLabel(L("sort_action"))
    }

    @MainActor
    private func delete(_ record: ScanRecord) {
        pendingUndo = DeletedScanSnapshot(
            barcode: record.barcode,
            productName: record.productName,
            brand: record.brand,
            imageURL: record.imageURL,
            timestamp: record.timestamp,
            verdict: record.verdict,
            category: record.category
        )
        pendingUndoID = UUID()
        modelContext.delete(record)
        try? modelContext.save()
    }

    @MainActor
    private func restorePendingScan() {
        guard let pendingUndo else { return }
        modelContext.insert(makeScanRecord(from: pendingUndo))
        try? modelContext.save()
        self.pendingUndo = nil
        pendingUndoID = nil
    }

    @MainActor
    private func clearHistory() {
        for record in records {
            modelContext.delete(record)
        }
        try? modelContext.save()
    }
}

private struct HistoryRow: View {
    let record: ScanRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                HistoryThumbnail(imageURLString: record.imageURL)

                VStack(alignment: .leading, spacing: 5) {
                    Text(record.productName?.isEmpty == false ? record.productName! : record.barcode)
                        .appFont(.headline, weight: .semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .truncationMode(.tail)

                    if let brand = record.brand, !brand.isEmpty {
                        Text(brand)
                            .appFont(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }

                    Text(record.timestamp.formatted(date: .abbreviated, time: .shortened))
                        .appFont(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                CapsuleChip(text: L("history_chip_open_result"), tint: .green)
            }

            HStack(spacing: 6) {
                if let verdict = record.verdict.map({ VeganStatus(persisted: $0) }) {
                    VerdictChip(status: verdict)
                }
                if let category = record.category {
                    ProductCategoryChip(category: category.productCategory())
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.10), lineWidth: 1)
        )
    }
}

private struct HistoryThumbnail: View {
    let imageURLString: String?

    var body: some View {
        Group {
            if let imageURLString, let url = URL(string: imageURLString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: 64, height: 64)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.quaternary)
            Image(systemName: "photo")
                .appFont(.title3)
                .foregroundStyle(.secondary)
        }
    }
}

private struct VeganBannerView: View {
    let analysis: VeganAnalysis
    let source: ProductSource
    let fromCache: Bool
    let cachedAt: Date?
    var onReportWrongVerdict: (() -> Void)? = nil
    var onShowIngredients: (() -> Void)? = nil
    @AppStorage(AccessibilityPreferences.colorblindPaletteKey) private var colorblindSafePalette = false
    @State private var detailsExpanded = false
    @State private var showingAllCauses = false

    var body: some View {
        let spec = bannerSpec
        let causes = verdictCauses(analysis.reason)
        let explanation = veganReasonText(analysis.reason, showAll: showingAllCauses) ?? spec.subtitle
        let visibleCauses = showingAllCauses ? causes : Array(causes.prefix(verdictPreviewLimit))
        let glossaryMatches = analysis.status == .vegan ? [] : glossaryIngredients(for: visibleCauses)

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: spec.symbol)
                    .appIconFont(size: 34, weight: .semibold)
                    .foregroundStyle(spec.foreground)
                    .accessibilityHidden(true)

                Text(spec.headline)
                    .appFont(.title2, weight: .bold)
                    .foregroundStyle(spec.foreground)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.trailing, onReportWrongVerdict == nil ? 0 : 36)

            Text(explanation)
                .appFont(.subheadline)
                .foregroundStyle(spec.foreground.opacity(0.96))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(explanation)

            if causes.count > verdictPreviewLimit {
                bannerButton(L(showingAllCauses ? "verdict_show_less" : "verdict_show_rest")) {
                    showingAllCauses.toggle()
                }
            }

            if !glossaryMatches.isEmpty {
                Text(L("glossary_result_hint_title"))
                    .appFont(.caption, weight: .bold)
                    .foregroundStyle(spec.foreground)
                    .accessibilityAddTraits(.isHeader)
                ForEach(glossaryMatches) { entry in
                    Text("\(entry.name): \(entry.explanation)")
                        .appFont(.subheadline)
                        .foregroundStyle(spec.foreground.opacity(0.96))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            bannerButton(L(detailsExpanded ? "verdict_details_hide" : "verdict_details_show")) {
                detailsExpanded.toggle()
            }

            if detailsExpanded {
                if let onShowIngredients {
                    bannerButton(L("verdict_show_ingredients"), action: onShowIngredients)
                }

                SourceCapsule(
                    text: LF("vegan_confidence_label", veganConfidenceText(analysis.confidence)),
                    foreground: spec.foreground
                )

                SourceCapsule(text: LF("data_source_label_format", source.displayName), foreground: spec.foreground)

                SourceCapsule(
                    text: fromCache
                        ? cachedAt.map { LF("result_cached_age", cacheAgeText($0)) } ?? L("result_cached")
                        : L("result_retrieved_online"),
                    foreground: spec.foreground
                )

                Text(L("open_food_facts_attribution"))
                    .appFont(.caption2)
                    .foregroundStyle(spec.foreground.opacity(0.9))
            }

        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(spec.background)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: spec.background.opacity(0.24), radius: 12, x: 0, y: 8)
        .accessibilityElement(children: .contain)
        .overlay(alignment: .topTrailing) {
            if let onReportWrongVerdict {
                Button(action: onReportWrongVerdict) {
                    Image(systemName: "exclamationmark.circle")
                        .appIconFont(size: 22, weight: .semibold)
                        .foregroundStyle(spec.foreground)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(6)
                .accessibilityLabel(L("report_wrong_verdict_action"))
                .accessibilityIdentifier("report-wrong-verdict")
            }
        }
    }

    private func bannerButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .appFont(.subheadline, weight: .semibold)
                .underline()
                .foregroundStyle(bannerSpec.foreground)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var bannerSpec: VeganBannerSpec {
        VeganBannerSpec(
            headline: resultHeadline(for: analysis),
            subtitle: resultSubtitle(for: analysis),
            background: veganVerdictColor(for: analysis.status, colorblindSafe: colorblindSafePalette),
            foreground: .white,
            symbol: verdictSymbol(for: analysis.status)
        )
    }
}

private func resultHeadline(for analysis: VeganAnalysis) -> String {
    analysis.status == .maybe && analysis.heuristic
        ? L("vegan_headline_maybe_heuristic")
        : verdictLabel(for: analysis.status)
}

private func resultSubtitle(for analysis: VeganAnalysis) -> String {
    switch analysis.status {
    case .vegan:
        return L("vegan_verdict_vegan_subtitle")
    case .notVegan:
        return analysis.heuristic
            ? L("vegan_verdict_not_vegan_heuristic_subtitle")
            : L("vegan_verdict_not_vegan_subtitle")
    case .maybe:
        if analysis.reason?.evidence.isEmpty == false {
            return L("vegan_verdict_maybe_origin_subtitle")
        }
        return analysis.heuristic
            ? L("vegan_verdict_maybe_heuristic_subtitle")
            : L("vegan_verdict_maybe_subtitle")
    case .unknown:
        return analysis.hasIngredientData
            ? L("vegan_verdict_unknown_subtitle")
            : L("vegan_verdict_unknown_no_ingredients_subtitle")
    }
}

private func veganConfidenceText(_ confidence: VeganConfidence) -> String {
    switch confidence {
    case .high:
        return L("vegan_confidence_high")
    case .medium:
        return L("vegan_confidence_medium")
    case .low:
        return L("vegan_confidence_low")
    }
}

private func verdictAnnouncement(for product: Product) -> String {
    let analysis = analyzeVegan(product)
    return verdictAccessibilityText(
        headline: resultHeadline(for: analysis),
        subtitle: veganReasonText(analysis.reason) ?? resultSubtitle(for: analysis),
        explanation: nil,
        confidence: LF("vegan_confidence_label", veganConfidenceText(analysis.confidence))
    )
}

func displayEvidenceLabel(_ raw: String) -> String {
    let tag = raw.trimmingCharacters(in: .whitespaces)
    let body: String
    if tag.range(of: "^[a-z]{2,3}:\\s*.+", options: .regularExpression) != nil,
       let colon = tag.firstIndex(of: ":") {
        body = String(tag[tag.index(after: colon)...])
    } else {
        body = tag
    }
    let words = body
        .replacingOccurrences(of: "_", with: " ")
        .replacingOccurrences(of: "-", with: " ")
        .components(separatedBy: .whitespaces)
        .filter { !$0.isEmpty }
        .map { $0.prefix(1).uppercased() + $0.dropFirst() }
    let result = words.joined(separator: " ")
    return result.isEmpty ? raw : result
}

func reasonNeedsOriginHint(_ source: VeganReasonSource, evidenceCount: Int) -> Bool {
    guard evidenceCount > 0 else { return false }
    switch source {
    case .flavourDairyName, .structuredDoubtfulIngredient, .additiveUncertain:
        return true
    default:
        return false
    }
}

private let verdictPreviewLimit = 3

func verdictCauses(_ reason: VeganReason?) -> [String] {
    guard let reason else { return [] }
    switch reason.source {
    case .structuredVeganIngredient, .decisiveTag, .veganSeal, .meatAlternativeCategory,
         .unverifiedNonVeganTag, .textPlantIngredients:
        return []
    default:
        var seen = Set<String>()
        return reason.evidence.compactMap { raw in
            let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, value != "en:non-vegan" else { return nil }
            let label = value.contains(":") ? displayEvidenceLabel(value) : value
            return seen.insert(label.lowercased()).inserted ? label : nil
        }
    }
}

func veganReasonText(_ reason: VeganReason?, showAll: Bool = false) -> String? {
    guard let reason else { return nil }
    let causes = verdictCauses(reason)
    let visibleEvidence = causes.prefix(showAll ? causes.count : verdictPreviewLimit)
    let evidence = visibleEvidence.joined(separator: ", ")
    let remaining = causes.count - visibleEvidence.count
    let evidenceWithRemainder: String
    if remaining > 0 {
        let remainder = String(format: L("vegan_reason_more"), remaining)
        evidenceWithRemainder = [evidence, remainder]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    } else {
        evidenceWithRemainder = evidence
    }

    let reasonText: String
    switch reason.source {
    case .structuredNonVeganIngredient:
        reasonText = String(format: L("vegan_reason_structured_non_vegan"), evidenceWithRemainder)
    case .structuredDoubtfulIngredient:
        reasonText = String(format: L("vegan_reason_structured_doubtful"), evidenceWithRemainder)
    case .flavourDairyName:
        reasonText = evidenceWithRemainder.isEmpty
            ? L("vegan_reason_flavour_dairy_name")
            : String(format: L("vegan_reason_flavour_dairy_name_named"), evidenceWithRemainder)
    case .structuredVeganIngredient:
        reasonText = L("vegan_reason_structured_vegan")
    case .decisiveTag:
        reasonText = L("vegan_reason_decisive_tag")
    case .heuristicText:
        reasonText = evidenceWithRemainder.isEmpty
            ? L("vegan_reason_heuristic_uncertain")
            : String(format: L("vegan_reason_heuristic"), evidenceWithRemainder)
    case .veganSeal:
        let name: String?
        switch reason.evidence.first?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "en:vegan-society": name = "The Vegan Society"
        case "en:v-label-vegan": name = "V-Label Vegan"
        case "en:european-vegetarian-union-vegan": name = "European Vegetarian Union"
        case "en:certified-vegan": name = "Certified Vegan"
        default: name = nil
        }
        reasonText = [L("vegan_reason_vegan_seal"), name].compactMap { $0 }.joined(separator: " ")
    case .meatAlternativeCategory:
        reasonText = L("vegan_reason_meat_category")
    case .additiveAnimal:
        reasonText = String(format: L("vegan_reason_additive_animal"), evidenceWithRemainder)
    case .additiveUncertain:
        reasonText = String(format: L("vegan_reason_additive_uncertain"), evidenceWithRemainder)
    case .tracesOnly:
        reasonText = String(format: L("vegan_reason_traces_only"), evidenceWithRemainder)
    case .sealConflict:
        reasonText = causes.isEmpty
            ? L("vegan_reason_conflicting_labels")
            : String(format: L("vegan_reason_seal_conflict"), evidenceWithRemainder)
    case .unverifiedNonVeganTag:
        reasonText = L("vegan_reason_unverified_non_vegan_tag")
    case .unconfirmedIngredients:
        reasonText = String(format: L("vegan_reason_unconfirmed_ingredients"), evidenceWithRemainder)
    case .textPlantIngredients:
        reasonText = L("vegan_reason_text_plant_ingredients")
    }
    guard reasonNeedsOriginHint(reason.source, evidenceCount: causes.count) else {
        return reasonText
    }
    let originKey = causes.count == 1
        ? "vegan_reason_check_origin_one"
        : "vegan_reason_check_origin_other"
    return "\(reasonText) \(L(originKey))"
}

private struct VeganBannerSpec {
    let headline: String
    let subtitle: String
    let background: Color
    let foreground: Color
    let symbol: String
}

private struct ProductHeaderCard: View {
    let product: Product
    let barcode: String

    var body: some View {
        HStack(spacing: 14) {
            if let imageURLString = product.imageUrl, let url = URL(string: imageURLString) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFit()
                            .frame(width: 76, height: 84)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    } else if phase.error == nil {
                        ProgressView().frame(width: 76, height: 84)
                    }
                }
                .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .appFont(.headline, weight: .bold)
                    .accessibilityAddTraits(.isHeader)
                if let brands = product.brands, !brands.isEmpty {
                    Text(brands).appFont(.subheadline).foregroundStyle(.secondary)
                }
                if let quantity = product.quantity, !quantity.isEmpty {
                    Text(quantity).appFont(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.10), lineWidth: 1)
        )
    }

    private var displayName: String {
        let trimmed = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? barcode : trimmed
    }
}

private struct IngredientsCard: View {
    let product: Product
    let watchedKeywords: [String]
    @Binding var expanded: Bool
    @AppStorage(AccessibilityPreferences.colorblindPaletteKey) private var colorblindSafePalette = false
    @State private var showTranslation = false
    @State private var selectedIngredient: IngredientItem?

    var body: some View {
        if #available(iOS 17.4, *), let ingredientText {
            cardContent
                .translationPresentation(
                    isPresented: $showTranslation,
                    text: ingredientText
                )
        } else {
            cardContent
        }
    }

    private var ingredientText: String? {
        product.ingredientsText?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? product.ingredientsText
            : nil
    }

    @ViewBuilder
    private var cardContent: some View {
        SimpleSectionCard(title: L("ingredients_title")) {
            let list = IngredientPreviewList(product.ingredients, keywords: watchedKeywords, text: ingredientText)
            if let summary = list.summary {
                Text(summary).appFont(.caption).foregroundStyle(.secondary)
            }
            if !list.items.isEmpty {
                IngredientPreview(expanded: $expanded) {
                    Text(list.paragraph(colorblindSafe: colorblindSafePalette))
                        .environment(\.openURL, OpenURLAction { url in
                            guard url.scheme == "ingredient", let index = Int(url.lastPathComponent),
                                  list.items.indices.contains(index), list.items[index].highlighted else { return .discarded }
                            selectedIngredient = list.items[index]
                            return .handled
                        })
                        .accessibilityLabel(list.items.map(\.accessibilityLabel).joined(separator: ", "))
                        .accessibilityActions {
                            ForEach(list.items.filter(\.highlighted)) { item in
                                Button(item.accessibilityLabel) { selectedIngredient = item }
                            }
                        }
                }
                if list.items.contains(where: { $0.kind == .animal || $0.kind == .doubtful }) {
                    Text(L("ingredients_legend")).appFont(.caption).foregroundStyle(.secondary)
                }
                if let ingredientText {
                    DisclosureGroup(L("ingredients_original")) {
                        Text(ingredientText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                }
            } else {
                IngredientPreview(expanded: $expanded) { Text(ingredientText ?? L("not_available")) }
            }
            if #available(iOS 17.4, *), ingredientText != nil {
                Button {
                    showTranslation = true
                } label: {
                    Text(L("ingredients_translate_action"))
                }
                .buttonStyle(.bordered)
            }
        }
        .sheet(item: $selectedIngredient) { item in
            IngredientDetails(item: item)
        }
    }
}

private struct IngredientItem: Identifiable {
    let id: Int
    let label: String
    let kind: IngredientKind
    let watched: Bool

    var highlighted: Bool { watched || kind == .animal || kind == .doubtful }
    var status: String { kind.spec(colorblindSafe: false).label }
    var accessibilityLabel: String { "\(label), \(status)" }
}

struct IngredientPreviewList {
    fileprivate let items: [IngredientItem]
    let summary: String?

    init(_ ingredients: [OffIngredient]?, keywords: [String], text: String? = nil) {
        let terms = keywords.map(normalizeWatchedKeyword).filter { !$0.isEmpty }
        let source = ingredients ?? []
        let parts = traceParts(text ?? "")
        let rows = source.enumerated().compactMap { index, ingredient -> IngredientItem? in
            guard let label = cleanFoodFactsLabel(ingredient.text) ?? cleanFoodFactsLabel(ingredient.id),
                  !isTraceIngredient(label, parts: parts) else { return nil }
            let normalized = normalizeWatchedKeyword(label)
            return IngredientItem(
                id: index, label: label,
                kind: IngredientKind(rawValue: ingredient.vegan?.lowercased() ?? "") ?? .unknown,
                watched: terms.contains { normalized.contains($0) }
            )
        }
        items = rows
        guard !rows.isEmpty, rows.count == source.count, !rows.contains(where: { $0.kind == .unknown }) else {
            summary = nil
            return
        }
        let groups = Dictionary(grouping: rows, by: \.kind)
        summary = LF("ingredients_count_summary", rows.count, groups[.vegan]?.count ?? 0,
                     groups[.animal]?.count ?? 0, groups[.doubtful]?.count ?? 0)
    }

    func paragraph(colorblindSafe: Bool) -> AttributedString {
        var result = AttributedString()
        for (index, item) in items.enumerated() {
            if index > 0 { result.append(AttributedString(", ")) }
            var segment = AttributedString(item.label)
            if item.highlighted {
                segment.link = URL(string: "ingredient://detail/\(index)")
                segment.foregroundColor = item.watched ? Color("AccentColor") : item.kind.spec(colorblindSafe: colorblindSafe).accent
                segment.inlinePresentationIntent = .stronglyEmphasized
                segment.underlineStyle = .single
            }
            result.append(segment)
        }
        return result
    }
}

private struct IngredientPreview<Content: View>: View {
    @Binding var expanded: Bool
    @ViewBuilder let content: Content
    @State private var truncated = false

    var body: some View {
        let paragraph = content.appFont(.body).fixedSize(horizontal: false, vertical: true)
        paragraph
            .lineLimit(expanded ? nil : 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { visible in
                    paragraph
                        .lineLimit(expanded ? 4 : nil)
                        .hidden()
                        .background {
                            GeometryReader { alternate in
                                let overflows = abs(alternate.size.height - visible.size.height) > 0.5
                                Color.clear.onChange(of: overflows, initial: true) { _, value in
                                    truncated = value
                                }
                            }
                        }
                }
                .allowsHitTesting(false)
            }
        if truncated {
            Button {
                expanded.toggle()
            } label: {
                Label(L(expanded ? "ingredients_collapse" : "ingredients_expand"),
                      systemImage: expanded ? "chevron.up" : "chevron.down")
            }
        }
    }
}

private struct IngredientDetails: View {
    let item: IngredientItem
    @Environment(\.dismiss) private var dismiss
    @AppStorage(WatchlistPreferences.ingredientKeywordsKey) private var storage = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(item.label).appFont(.headline)
                    LabeledContent(L("additive_origin_label"), value: item.status)
                    if item.kind == .doubtful || item.kind == .unknown {
                        Text(L("vegan_reason_check_origin_one"))
                    }
                }
                Section(L("glossary_title")) {
                    ForEach(glossaryIngredients(for: item.label)) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.name).appFont(.headline)
                            Text(entry.explanation)
                        }
                    }
                    NavigationLink(L("glossary_action")) { GlossaryScreen() }
                }
                let keywords = WatchlistPreferences.decode(storage)
                let watched = keywords.map(normalizeWatchedKeyword).contains(normalizeWatchedKeyword(item.label))
                Button {
                    storage = WatchlistPreferences.encode(keywords + [item.label])
                } label: {
                    Label(L(watched ? "ingredients_watched" : "ingredients_watch"),
                          systemImage: watched ? "checkmark" : "plus")
                }
                .disabled(watched || item.label.contains(where: \.isNewline))
            }
            .navigationTitle(L("ingredients_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(L("done")) { dismiss() } }
        }
    }
}

private struct SimpleSectionCard<Content: View>: View {
    let title: String
    var collapsible = false
    @ViewBuilder let content: Content

    private var heading: some View {
        Text(title)
            .appFont(.headline, weight: .semibold)
            .foregroundStyle(.primary)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if collapsible {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 12) { content }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                } label: {
                    heading
                }
            } else {
                heading
                content
            }
        }
        .appFont(.body)
        .foregroundStyle(.primary)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.10), lineWidth: 1)
        )
    }
}

private struct AllergenWarningCard: View {
    let matches: [AllergenDisplayItem]

    var body: some View {
        let labels = matches.map(\.label).joined(separator: ", ")

        VStack(alignment: .leading, spacing: 10) {
            Text(L("allergen_warning_title"))
                .appFont(.headline, weight: .bold)
                .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.16))

            Text(String(format: L("allergen_warning_message"), labels))
                .appFont(.body)
                .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.16))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 1.0, green: 0.92, blue: 0.93))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct WatchlistWarningCard: View {
    let matches: WatchlistMatches

    var body: some View {
        let additiveLabels = matches.additives.joined(separator: ", ")
        let keywordLabels = matches.ingredientKeywords.joined(separator: ", ")
        VStack(alignment: .leading, spacing: 10) {
            Text(L("watchlist_warning_title"))
                .appFont(.headline, weight: .bold)
                .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.16))

            if !matches.additives.isEmpty {
                Text(String(format: L("watchlist_warning_additives"), additiveLabels))
            }
            if !matches.ingredientKeywords.isEmpty {
                Text(String(format: L("watchlist_warning_keywords"), keywordLabels))
            }
        }
        .appFont(.body)
        .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.16))
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 1.0, green: 0.92, blue: 0.93))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct AllergensCard: View {
    let title: String
    let values: [AllergenDisplayItem]
    let traces: [AllergenDisplayItem]
    let highlightedKeys: Set<String>

    private func labels(_ key: String, _ items: [AllergenDisplayItem]) -> Text {
        var text = AttributedString(LF(key, items.map(\.label).joined(separator: ", ")))
        for item in items where highlightedKeys.contains(item.key ?? "") {
            if let range = text.range(of: item.label) {
                text[range].foregroundColor = .red
                text[range].inlinePresentationIntent = .stronglyEmphasized
            }
        }
        return Text(text)
    }

    var body: some View {
        if !values.isEmpty || !traces.isEmpty {
            SimpleSectionCard(title: title, collapsible: true) {
                if !values.isEmpty {
                    labels("result_declared", values)
                }
                if !traces.isEmpty {
                    labels("result_may_contain", traces)
                }
                Text(L("result_check_pack"))
                    .appFont(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct SourceCapsule: View {
    let text: String
    let foreground: Color

    var body: some View {
        Text(text)
            .appFont(.caption, weight: .semibold)
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(foreground.opacity(0.14))
            .clipShape(Capsule())
    }
}

private struct CapsuleChip: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .appFont(.caption, weight: .semibold)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14))
            .clipShape(Capsule())
    }
}

private struct LoadingStateView: View {
    let progress: FetchProgress
    let onCancel: () -> Void

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 16) {
                ProgressView()
                Text(loadingText)
                    .appFont(.headline)
                    .foregroundStyle(.secondary)
                Button(L("cancel"), action: onCancel)
                    .buttonStyle(.bordered)
            }
            .padding(28)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding()

            Spacer()
        }
    }

    private var loadingText: String {
        switch progress {
        case .querying(let source):
            return LF("loading_product_source", source.displayName)
        case .queryingSiblings:
            return L("loading_product_siblings")
        }
    }
}

private struct EmptyResultStateView: View {
    let icon: String
    let title: String
    let message: String
    let primaryActionTitle: String
    let primaryAction: () -> Void
    let secondaryActionTitle: String?
    let secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .appIconFont(size: 42, weight: .semibold)
                .foregroundStyle(.green)

            Text(title)
                .appFont(.title2, weight: .bold)
                .multilineTextAlignment(.center)

            Text(message)
                .appFont(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(primaryActionTitle, action: primaryAction)
                .buttonStyle(.borderedProminent)
                .tint(Color("AccentColor"))

            if let secondaryActionTitle, let secondaryAction {
                Button(secondaryActionTitle, action: secondaryAction)
                    .buttonStyle(.bordered)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding()
    }
}

private struct ErrorStateView: View {
    let icon: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .appIconFont(size: 42, weight: .semibold)
                .foregroundStyle(.red)

            Text(title)
                .appFont(.title2, weight: .bold)
                .multilineTextAlignment(.center)

            Text(message)
                .appFont(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .tint(Color("AccentColor"))
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding()
    }
}

private enum IngredientKind: String {
    case vegan = "yes"
    case animal = "no"
    case doubtful = "maybe"
    case unknown

    func spec(colorblindSafe: Bool) -> IngredientKindSpec {
        switch self {
        case .vegan:
            let color = veganVerdictColor(for: .vegan, colorblindSafe: colorblindSafe)
            return IngredientKindSpec(
                label: L("ingredient_status_vegan"),
                accent: color,
                rowBackground: color.opacity(0.10)
            )
        case .animal:
            let color = veganVerdictColor(for: .notVegan, colorblindSafe: colorblindSafe)
            return IngredientKindSpec(
                label: L("ingredient_status_animal"),
                accent: color,
                rowBackground: color.opacity(0.10)
            )
        case .doubtful:
            let color = veganVerdictColor(for: .maybe, colorblindSafe: colorblindSafe)
            return IngredientKindSpec(
                label: L("ingredient_status_doubtful"),
                accent: color,
                rowBackground: color.opacity(0.10)
            )
        case .unknown:
            return IngredientKindSpec(
                label: L("ingredient_status_unknown"),
                accent: .secondary,
                rowBackground: Color.secondary.opacity(0.10)
            )
        }
    }
}

private struct IngredientKindSpec {
    let label: String
    let accent: Color
    let rowBackground: Color
}

private struct NutritionGrid: View {
    let product: Product
    let facts: NutritionFacts?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if facts?.basis == .prepared {
                Text(L("nutrition_prepared_note"))
                    .appFont(.body)
                    .foregroundStyle(.secondary)
            }
            if let facts {
                NutritionRow(label: L("nutrition_energy"), value: energyRowValue(facts))
                NutritionRow(label: L("nutrition_fat"), value: format(facts.fat, unit: "g"))
                NutritionRow(label: L("nutrition_saturated_fat"), value: format(facts.saturatedFat, unit: "g"))
                NutritionRow(label: L("nutrition_carbohydrates"), value: format(facts.carbohydrates, unit: "g"))
                NutritionRow(label: L("nutrition_sugars"), value: format(facts.sugars, unit: "g"))
                if let addedSugars = facts.addedSugars, addedSugars >= 0 {
                    let formatted = formatNumber(addedSugars)
                    NutritionRow(
                        label: L("nutrition_added_sugars"),
                        value: LF("nutrition_added_sugars_value", formatted, formatted)
                    )
                }
                NutritionRow(label: L("nutrition_salt"), value: format(facts.salt, unit: "g"))
                NutritionRow(label: L("nutrition_proteins"), value: format(facts.proteins, unit: "g"))
            } else {
                Text(L("nutrition_unavailable"))
                    .appFont(.body)
            }
            if !product.nutrientLevelEntries.isEmpty {
                Text(L("nutrient_levels_title"))
                    .appFont(.headline, weight: .semibold)
                    .foregroundStyle(Color("AccentColor"))
                    .padding(.top, 4)
                ForEach(Array(product.nutrientLevelEntries.enumerated()), id: \.offset) { _, entry in
                    let label = nutrientLevelLabel(entry.key)
                    let level = nutrientLevelText(entry.level)
                    HStack {
                        Text(label)
                        Spacer()
                        Text(level)
                            .appFont(.footnote, weight: .semibold)
                            .foregroundStyle(nutrientLevelColors(entry.level).foreground)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(nutrientLevelColors(entry.level).background)
                            .clipShape(Capsule())
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(LF("nutrient_level_content_description", label, level))
                }
            }
        }
    }

    private func formatNumber(_ value: Double) -> String {
        if value.rounded() == value {
            return "\(Int(value))"
        }
        return String(format: "%.1f", value)
    }

    private func format(_ value: Double?, unit: String) -> String {
        guard let value else { return L("not_available") }
        if value.rounded() == value {
            return "\(Int(value)) \(unit)"
        }
        return String(format: "%.1f %@", value, unit)
    }

    private func energyRowValue(_ facts: NutritionFacts) -> String {
        if let energyKcal = facts.energyKcal {
            return format(energyKcal, unit: "kcal")
        }
        return format(facts.energyKj, unit: "kJ")
    }

    private func nutrientLevelLabel(_ key: NutrientLevelKey) -> String {
        switch key {
        case .fat:
            return L("nutrition_fat")
        case .saturatedFat:
            return L("nutrition_saturated_fat")
        case .sugars:
            return L("nutrition_sugars")
        case .salt:
            return L("nutrition_salt")
        }
    }

    private func nutrientLevelText(_ level: NutrientLevelValue) -> String {
        switch level {
        case .low:
            return L("nutrient_level_low")
        case .moderate:
            return L("nutrient_level_moderate")
        case .high:
            return L("nutrient_level_high")
        }
    }
}

private struct MacroDistribution {
    let proteins: Double
    let fats: Double
    let carbohydrates: Double
    let total: Double

    init?(facts: NutritionFacts?) {
        guard
            let proteins = facts?.proteins,
            let fats = facts?.fat,
            let carbohydrates = facts?.carbohydrates
        else {
            return nil
        }

        let safeProteins = max(proteins, 0)
        let safeFats = max(fats, 0)
        let safeCarbohydrates = max(carbohydrates, 0)
        let total = safeProteins + safeFats + safeCarbohydrates
        guard total > 0 else { return nil }

        self.proteins = safeProteins
        self.fats = safeFats
        self.carbohydrates = safeCarbohydrates
        self.total = total
    }

    var segments: [MacroSegment] {
        [
            MacroSegment(
                label: L("macro_proteins_label"),
                grams: proteins,
                share: proteins / total,
                color: Color(red: 0.18, green: 0.49, blue: 0.20),
                foreground: .white
            ),
            MacroSegment(
                label: L("macro_fat_label"),
                grams: fats,
                share: fats / total,
                color: Color(red: 0.96, green: 0.66, blue: 0.00),
                foreground: Color(red: 0.15, green: 0.18, blue: 0.20)
            ),
            MacroSegment(
                label: L("macro_carbohydrates_label"),
                grams: carbohydrates,
                share: carbohydrates / total,
                color: Color(red: 0.08, green: 0.39, blue: 0.74),
                foreground: .white
            ),
        ]
    }
}

private struct MacroSegment: Identifiable {
    let label: String
    let grams: Double
    let share: Double
    let color: Color
    let foreground: Color

    var id: String { label }
}

private struct MacroDistributionView: View {
    let distribution: MacroDistribution

    var body: some View {
        let segments = distribution.segments
        VStack(alignment: .leading, spacing: 10) {
            Chart(segments) { segment in
                SectorMark(
                    angle: .value(segment.label, segment.share),
                    innerRadius: .ratio(0.6),
                    angularInset: 1.2
                )
                .foregroundStyle(segment.color)
            }
            .frame(height: 184)
            .chartLegend(.hidden)
            .accessibilityLabel(
                LF(
                    "macro_chart_content_description",
                    formatMacroValue(distribution.proteins),
                    formatMacroPercent(segments[0].share),
                    formatMacroValue(distribution.fats),
                    formatMacroPercent(segments[1].share),
                    formatMacroValue(distribution.carbohydrates),
                    formatMacroPercent(segments[2].share)
                )
            )

            VStack(alignment: .leading, spacing: 6) {
                ForEach(segments) { segment in
                    MacroLegendRow(segment: segment)
                }
            }
        }
    }
}

private struct MacroLegendRow: View {
    let segment: MacroSegment

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(segment.color)
                .frame(width: 12, height: 12)
                .padding(.top, 4)

            Text(
                LF(
                    "macro_legend_format",
                    segment.label,
                    formatMacroValue(segment.grams),
                    formatMacroPercent(segment.share)
                )
            )
            .appFont(.footnote)
            .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
    }
}

private struct NutriScoreBadgeView: View {
    let grade: String

    var body: some View {
        let colors = nutriScoreColors(grade)
        Text(grade)
            .appFont(.title3, weight: .bold)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(colors.background)
            )
            .accessibilityLabel(LF("nutriscore_badge_content_description", grade))
    }
}

private struct NutriScoreColors {
    let background: Color
    let foreground: Color
}

private func nutriScoreColors(_ grade: String) -> NutriScoreColors {
    switch grade.uppercased() {
    case "A":
        return NutriScoreColors(background: Color(red: 0.18, green: 0.49, blue: 0.20), foreground: .white)
    case "B":
        return NutriScoreColors(background: Color(red: 0.49, green: 0.70, blue: 0.20), foreground: Color(red: 0.15, green: 0.18, blue: 0.20))
    case "C":
        return NutriScoreColors(background: Color(red: 0.99, green: 0.85, blue: 0.16), foreground: Color(red: 0.15, green: 0.18, blue: 0.20))
    case "D":
        return NutriScoreColors(background: Color(red: 0.96, green: 0.49, blue: 0.00), foreground: .white)
    case "E":
        return NutriScoreColors(background: Color(red: 0.76, green: 0.16, blue: 0.16), foreground: .white)
    default:
        return NutriScoreColors(background: Color.secondary.opacity(0.2), foreground: .primary)
    }
}

private func formatMacroValue(_ value: Double) -> String {
    if value.rounded() == value {
        return String(format: "%.0f", value)
    }
    return String(format: "%.1f", value)
}

private func formatMacroPercent(_ value: Double) -> String {
    String(format: "%.0f", value * 100)
}

private struct NutritionRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .layoutPriority(1)
            Spacer()
            Text(value)
                .appFont(.body, weight: .semibold)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(value)")
    }
}

private struct ScoreExplanation: Identifiable {
    let id: String
    let titleKey: String
    let bodyKey: String
    let greenScoreBreakdown: GreenScoreBreakdown?
}

private struct ScoresCard: View {
    let product: Product
    let onScoreTap: (ScoreExplanation) -> Void

    var body: some View {
        let nutriScore = normalizedScore(product.nutriscoreGrade)
        let greenScore = product.greenScoreGrade
        let greenScoreValue = product.greenScoreValue
        let novaGroup = product.novaGroup.flatMap { (1...4).contains($0) ? $0 : nil }
        let carbonFootprint = product.carbonFootprint
        let environmentalImpact = product.environmentalImpact

        return Group {
            if nutriScore == nil && greenScore == nil && novaGroup == nil &&
                carbonFootprint == nil && environmentalImpact == nil {
                EmptyView()
            } else {
                SimpleSectionCard(title: L("product_scores_title")) {
                    HStack(alignment: .top, spacing: 16) {
                        if let nutriScore {
                            Button {
                                onScoreTap(
                                    ScoreExplanation(
                                        id: "nutriscore",
                                        titleKey: "score_info_nutriscore_title",
                                        bodyKey: "score_info_nutriscore_body",
                                        greenScoreBreakdown: nil
                                    )
                                )
                            } label: {
                                ScoreColumn(label: L("nutriscore_badge_title")) {
                                    NutriScoreBadgeView(grade: nutriScore)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(L("score_info_tap_hint"))
                        }
                        if let greenScore {
                            Button {
                                onScoreTap(
                                    ScoreExplanation(
                                        id: "green-score",
                                        titleKey: "score_info_green_score_title",
                                        bodyKey: "score_info_green_score_body",
                                        greenScoreBreakdown: product.greenScoreBreakdown
                                    )
                                )
                            } label: {
                                ScoreColumn(label: L("green_score_badge_title")) {
                                    VStack(spacing: 6) {
                                        GreenScoreBadgeView(grade: greenScore)
                                        if let greenScoreValue {
                                            Text(LF("green_score_value", greenScoreValue))
                                                .appFont(.caption)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(L("score_info_tap_hint"))
                        }
                        if let novaGroup {
                            Button {
                                onScoreTap(
                                    ScoreExplanation(
                                        id: "nova",
                                        titleKey: "score_info_nova_title",
                                        bodyKey: "score_info_nova_body",
                                        greenScoreBreakdown: nil
                                    )
                                )
                            } label: {
                                ScoreColumn(label: L("nova_group_badge_title")) {
                                    NovaGroupBadgeView(group: novaGroup)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(L("score_info_tap_hint"))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let carbonFootprint {
                        let source = carbonFootprintSourceText(carbonFootprint.source)
                        let level = product.carbonFootprintLevel
                        let value = LF(
                            "carbon_footprint_value",
                            formatCarbonFootprint(carbonFootprint.value)
                        )
                        Button {
                            onScoreTap(
                                ScoreExplanation(
                                    id: "carbon-footprint",
                                    titleKey: "score_info_carbon_footprint_title",
                                    bodyKey: "score_info_carbon_footprint_body",
                                    greenScoreBreakdown: nil
                                )
                            )
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(L("carbon_footprint_title"))
                                        .appFont(.footnote, weight: .semibold)
                                    Text(value)
                                        .appFont(.subheadline, weight: .semibold)
                                    if let level {
                                        Text(carbonFootprintLevelText(level))
                                            .appFont(.caption, weight: .semibold)
                                            .foregroundStyle(nutrientLevelColors(level).foreground)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(nutrientLevelColors(level).background)
                                            .clipShape(Capsule())
                                    }
                                }
                                Spacer()
                                Text(source)
                                    .appFont(.caption)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            "\(L("carbon_footprint_title")), \(value), " +
                                "\(level.map(carbonFootprintLevelText) ?? ""), \(source)"
                        )
                        .accessibilityHint(L("score_info_tap_hint"))
                    }
                    if let environmentalImpact {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L("sustainability_impact_title"))
                                .appFont(.headline, weight: .semibold)
                                .foregroundStyle(Color("AccentColor"))
                            if carbonFootprint != nil || !environmentalImpact.stages.isEmpty {
                                EnvironmentalScale(
                                    impact: environmentalImpact,
                                    footprint: carbonFootprint,
                                    level: product.carbonFootprintLevel
                                )
                            }
                            if !environmentalImpact.stages.isEmpty {
                                EnvironmentalStages(stages: environmentalImpact.stages)
                            }
                            if !environmentalImpact.packaging.isEmpty {
                                EnvironmentalPackagingSection(components: environmentalImpact.packaging)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct EnvironmentalScale: View {
    let impact: EnvironmentalImpact
    let footprint: CarbonFootprint?
    let level: CarbonFootprintLevel?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let value = footprint?.value ?? impact.stages.reduce(0) { $0 + $1.gramsPer100g }
        let resolvedLevel = level ?? carbonFootprintLevelFor(value)
        let valueText = LF("carbon_footprint_value", formatCarbonFootprint(value))
        let levelText = carbonFootprintLevelText(resolvedLevel)
        VStack(alignment: .leading, spacing: 6) {
            Text(L("env_scale_title"))
                .appFont(.subheadline, weight: .semibold)
            GeometryReader { geometry in
                let lowWidth = geometry.size.width * 150 / 800
                let moderateWidth = geometry.size.width * 350 / 800
                ZStack(alignment: .leading) {
                    HStack(spacing: 0) {
                        Rectangle().fill(carbonFootprintColor(.low, dark: colorScheme == .dark)).frame(width: lowWidth)
                        Rectangle().fill(carbonFootprintColor(.moderate, dark: colorScheme == .dark)).frame(width: moderateWidth)
                        Rectangle().fill(carbonFootprintColor(.high, dark: colorScheme == .dark))
                    }
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 4, height: 26)
                        .offset(x: max(0, min(geometry.size.width - 4, geometry.size.width * CGFloat(value) / 800 - 2)))
                }
                .clipShape(Capsule())
                .accessibilityHidden(true)
            }
            .frame(height: 26)
            Text(valueText).appFont(.subheadline, weight: .semibold)
            Text(levelText).appFont(.caption, weight: .semibold)
            if let categoryName = impact.categoryName {
                Text(LF("env_category_reference", categoryName)).appFont(.caption)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(L("env_scale_title")), \(valueText), \(levelText)")
    }
}

private struct EnvironmentalStages: View {
    let stages: [CarbonFootprintStage]
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("env_stages_title"))
                .appFont(.subheadline, weight: .semibold)
            GeometryReader { geometry in
                HStack(spacing: 0) {
                    ForEach(stages.indices, id: \.self) { index in
                        Rectangle()
                            .fill(environmentalStageColor(stages[index].stage, dark: colorScheme == .dark))
                            .frame(width: geometry.size.width * CGFloat(stages[index].sharePercent) / 100)
                    }
                }
                .clipShape(Capsule())
                .accessibilityHidden(true)
            }
            .frame(height: 18)
            ForEach(stages.indices, id: \.self) { index in
                let stage = stages[index]
                HStack(spacing: 8) {
                    Circle()
                        .fill(environmentalStageColor(stage.stage, dark: colorScheme == .dark))
                        .frame(width: 12, height: 12)
                    Text(
                        LF(
                            "env_stage_entry",
                            environmentalStageName(stage.stage),
                            stage.sharePercent,
                            formatCarbonFootprint(stage.gramsPer100g)
                        )
                    )
                }
            }
            Text(L("sustainability_stage_note"))
                .appFont(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

private struct EnvironmentalPackagingSection: View {
    let components: [PackagingComponent]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L("env_packaging_title"))
                .appFont(.subheadline, weight: .semibold)
            ForEach(components.indices, id: \.self) { index in
                let component = components[index]
                let shape = component.shapeTag.flatMap { environmentalShapeLabelKeys[$0] }.map { L($0) }
                let material = component.materialTag.flatMap { environmentalMaterialLabelKeys[$0] }.map { L($0) }
                let recycling = component.recyclingTag.flatMap { environmentalRecyclingLabelKeys[$0] }.map { L($0) }
                let name: String? = {
                    switch (shape, material) {
                    case let (shape?, material?): return LF("env_packaging_component", shape, material)
                    case let (shape?, nil): return shape
                    case let (nil, material?): return material
                    default: return nil
                    }
                }()
                if let name {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recycling.map { LF("env_packaging_component_with_recycling", name, $0) } ?? name)
                        switch component.recyclability {
                        case .nonRecyclable:
                            Text(L("env_packaging_non_recyclable")).appFont(.footnote).foregroundStyle(.secondary)
                        case .maybeNonRecyclable:
                            Text(L("env_packaging_maybe_non_recyclable")).appFont(.footnote).foregroundStyle(.secondary)
                        case .recyclable, .unknown:
                            EmptyView()
                        }
                    }
                }
            }
        }
    }
}

private func carbonFootprintColor(_ level: CarbonFootprintLevel, dark: Bool) -> Color {
    switch (level, dark) {
    case (.low, false): return Color(red: 0.22, green: 0.60, blue: 0.28)
    case (.moderate, false): return Color(red: 0.95, green: 0.67, blue: 0.12)
    case (.high, false): return Color(red: 0.80, green: 0.20, blue: 0.20)
    case (.low, true): return Color(red: 0.35, green: 0.75, blue: 0.40)
    case (.moderate, true): return Color(red: 1.00, green: 0.76, blue: 0.24)
    case (.high, true): return Color(red: 1.00, green: 0.36, blue: 0.36)
    }
}

private func environmentalStageColor(_ stage: CarbonStage, dark: Bool) -> Color {
    switch (stage, dark) {
    case (.agriculture, false): return Color(red: 0.25, green: 0.55, blue: 0.28)
    case (.processing, false): return Color(red: 0.42, green: 0.38, blue: 0.72)
    case (.transport, false): return Color(red: 0.10, green: 0.45, blue: 0.70)
    case (.packaging, false): return Color(red: 0.82, green: 0.46, blue: 0.15)
    case (.distribution, false): return Color(red: 0.65, green: 0.30, blue: 0.58)
    case (.consumption, false): return Color(red: 0.30, green: 0.48, blue: 0.50)
    case (.agriculture, true): return Color(red: 0.42, green: 0.78, blue: 0.45)
    case (.processing, true): return Color(red: 0.65, green: 0.60, blue: 0.95)
    case (.transport, true): return Color(red: 0.35, green: 0.68, blue: 0.94)
    case (.packaging, true): return Color(red: 1.00, green: 0.67, blue: 0.30)
    case (.distribution, true): return Color(red: 0.90, green: 0.48, blue: 0.82)
    case (.consumption, true): return Color(red: 0.50, green: 0.72, blue: 0.75)
    }
}

private func environmentalStageName(_ stage: CarbonStage) -> String {
    switch stage {
    case .agriculture: return L("env_stage_agriculture")
    case .processing: return L("env_stage_processing")
    case .transport: return L("env_stage_transport")
    case .packaging: return L("env_stage_packaging")
    case .distribution: return L("env_stage_distribution")
    case .consumption: return L("env_stage_consumption")
    }
}

private struct EnvironmentalGreenScore: View {
    let breakdown: GreenScoreBreakdown

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("env_green_score_breakdown_title"))
                .appFont(.subheadline, weight: .semibold)
            if let baseScore = breakdown.baseScore {
                EnvironmentalScoreRow(
                    label: L("env_green_score_base"),
                    points: baseScore,
                    signed: false,
                    accessibilityLabel: nil
                )
            }
            ForEach(breakdown.adjustments.indices, id: \.self) { index in
                EnvironmentalAdjustmentRow(adjustment: breakdown.adjustments[index])
            }
            if let finalScore = breakdown.finalScore, let grade = breakdown.grade {
                Text(LF("env_green_score_total", finalScore, grade))
                    .appFont(.subheadline, weight: .semibold)
            }
        }
    }
}

private struct EnvironmentalScoreRow: View {
    let label: String
    let points: Int
    var signed: Bool = true
    let accessibilityLabel: String?

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(signed ? signedEnvironmentalPoints(points) : "\(points)")
                .fontWeight(.semibold)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel ?? "\(label), \(LF("env_green_score_points_a11y", points))")
    }
}

private struct EnvironmentalAdjustmentRow: View {
    let adjustment: GreenScoreAdjustment

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            EnvironmentalScoreRow(
                label: environmentalAdjustmentName(adjustment.kind),
                points: adjustment.points,
                accessibilityLabel: "\(environmentalAdjustmentName(adjustment.kind)), \(LF("env_green_score_points_a11y", adjustment.points))"
            )
            if adjustment.unknownOrigin {
                Text(L("env_green_score_origin_unknown"))
                    .appFont(.footnote)
                    .foregroundStyle(.secondary)
            }
            if adjustment.noProductionLabel {
                Text(L("env_green_score_no_label"))
                    .appFont(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private func environmentalAdjustmentName(_ kind: GreenScoreAdjustmentKind) -> String {
    switch kind {
    case .packaging: return L("env_green_score_adjustment_packaging")
    case .origins: return L("env_green_score_adjustment_origins")
    case .productionSystem: return L("env_green_score_adjustment_production")
    case .threatenedSpecies: return L("env_green_score_adjustment_species")
    }
}

private func signedEnvironmentalPoints(_ points: Int) -> String {
    if points > 0 { return "+\(points)" }
    if points < 0 { return "−\(abs(points))" }
    return "0"
}

private struct ScoreInfoSheet: View {
    let explanation: ScoreExplanation

    var body: some View {
        ScrollView {
            SimpleSectionCard(title: L(explanation.titleKey)) {
                Text(L(explanation.bodyKey))
                if let breakdown = explanation.greenScoreBreakdown {
                    EnvironmentalGreenScore(breakdown: breakdown)
                }
            }
            .padding()
        }
        .presentationDetents([.medium, .large])
    }
}

private struct PalmOilCard: View {
    let tags: [String]?

    var body: some View {
        if let status = palmOilStatus(tags) {
            let colors = palmOilColors(status)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "leaf")
                        .foregroundStyle(colors.accent)
                    Text(L("palm_oil_title"))
                        .appFont(.headline, weight: .bold)
                        .foregroundStyle(colors.accent)
                }
                Text(palmOilStatusText(status))
                    .appFont(.body, weight: .semibold)
                    .foregroundStyle(colors.text)
                Text(L("palm_oil_note"))
                    .appFont(.body)
                    .foregroundStyle(colors.text.opacity(0.85))
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(colors.background)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}

private struct PalmOilColors {
    let background: Color
    let accent: Color
    let text: Color
}

private func palmOilColors(_ status: PalmOilStatus) -> PalmOilColors {
    switch status {
    case .present:
        return PalmOilColors(
            background: Color(red: 1.0, green: 0.95, blue: 0.88),
            accent: Color(red: 0.90, green: 0.32, blue: 0.00),
            text: Color(red: 0.11, green: 0.11, blue: 0.12)
        )
    case .maybe:
        return PalmOilColors(
            background: Color(red: 1.0, green: 0.97, blue: 0.88),
            accent: Color(red: 0.55, green: 0.43, blue: 0.00),
            text: Color(red: 0.11, green: 0.11, blue: 0.12)
        )
    case .free:
        return PalmOilColors(
            background: Color(red: 0.91, green: 0.97, blue: 0.92),
            accent: Color(red: 0.18, green: 0.49, blue: 0.20),
            text: Color(red: 0.11, green: 0.11, blue: 0.12)
        )
    }
}

private func palmOilStatusText(_ status: PalmOilStatus) -> String {
    switch status {
    case .present:
        return L("palm_oil_present")
    case .maybe:
        return L("palm_oil_maybe")
    case .free:
        return L("palm_oil_free")
    }
}

private func normalizedScore(_ value: String?) -> String? {
    let normalized = value?
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .uppercased()
    guard let normalized, !normalized.isEmpty else {
        return nil
    }
    return normalized
}

private struct NutrientLevelColors {
    let background: Color
    let foreground: Color
}

private func nutrientLevelColors(_ level: NutrientLevelValue) -> NutrientLevelColors {
    switch level {
    case .low:
        return NutrientLevelColors(
            background: Color(red: 0.180, green: 0.490, blue: 0.196),
            foreground: .white
        )
    case .moderate:
        return NutrientLevelColors(
            background: Color(red: 0.976, green: 0.659, blue: 0.145),
            foreground: Color(red: 0.122, green: 0.161, blue: 0.216)
        )
    case .high:
        return NutrientLevelColors(
            background: Color(red: 0.776, green: 0.157, blue: 0.157),
            foreground: .white
        )
    }
}

private func carbonFootprintSourceText(_ source: CarbonFootprintSource) -> String {
    switch source {
    case .declared:
        return L("carbon_footprint_source_declared")
    case .estimated:
        return L("carbon_footprint_source_estimated")
    }
}

private func carbonFootprintLevelText(_ level: CarbonFootprintLevel) -> String {
    switch level {
    case .low:
        return L("carbon_footprint_level_low")
    case .moderate:
        return L("carbon_footprint_level_moderate")
    case .high:
        return L("carbon_footprint_level_high")
    }
}

private func nutrientLevelColors(_ level: CarbonFootprintLevel) -> NutrientLevelColors {
    switch level {
    case .low:
        return nutrientLevelColors(NutrientLevelValue.low)
    case .moderate:
        return nutrientLevelColors(NutrientLevelValue.moderate)
    case .high:
        return nutrientLevelColors(NutrientLevelValue.high)
    }
}

private func formatCarbonFootprint(_ value: Double) -> String {
    if value >= 10 {
        return String(format: "%.0f", value)
    }
    return String(format: "%.1f", value)
}

private struct ScoreColumn<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .center, spacing: 6) {
            Text(label)
                .appFont(.footnote, weight: .semibold)
                .multilineTextAlignment(.center)
            content
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct GreenScoreBadgeView: View {
    let grade: String

    var body: some View {
        let colors = nutriScoreColors(grade)
        Text(grade)
            .appFont(.title3, weight: .bold)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(colors.background)
            )
            .accessibilityLabel(LF("green_score_badge_content_description", grade))
    }
}

private struct NovaGroupBadgeView: View {
    let group: Int

    var body: some View {
        let colors = novaGroupColors(group)
        Text("\(L("nova_group_badge_title")) \(group)")
            .appFont(.subheadline, weight: .bold)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(colors.background)
            .clipShape(Capsule())
            .accessibilityLabel(LF("nova_group_badge_content_description", group))
    }
}

private func novaGroupColors(_ group: Int) -> NutriScoreColors {
    switch group {
    case 1:
        return NutriScoreColors(background: Color(red: 0.18, green: 0.49, blue: 0.20), foreground: .white)
    case 2:
        return NutriScoreColors(background: Color(red: 0.49, green: 0.70, blue: 0.20), foreground: Color(red: 0.15, green: 0.18, blue: 0.20))
    case 3:
        return NutriScoreColors(background: Color(red: 0.96, green: 0.49, blue: 0.00), foreground: .white)
    case 4:
        return NutriScoreColors(background: Color(red: 0.76, green: 0.16, blue: 0.16), foreground: .white)
    default:
        return NutriScoreColors(background: Color.secondary.opacity(0.2), foreground: .primary)
    }
}

private struct AdditivesCard: View {
    let product: Product
    let highlightedCodes: Set<String>
    let onAdditiveTap: (AdditiveEntry) -> Void

    var body: some View {
        let items = additiveDisplayItems(for: product.additivesTags)
        if !items.isEmpty {
            SimpleSectionCard(title: L("additives_title"), collapsible: true) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(items) { item in
                        if let additive = item.additive {
                            Button {
                                onAdditiveTap(additive)
                            } label: {
                                AdditiveChipView(item: item, highlighted: highlightedCodes.contains(item.code))
                            }
                            .buttonStyle(.plain)
                        } else {
                            AdditiveChipView(item: item, highlighted: highlightedCodes.contains(item.code))
                        }
                    }
                    NavigationLink(L("glossary_action")) { GlossaryScreen() }
                }
            }
        }
    }
}

private struct AdditiveDisplayItem: Identifiable {
    let code: String
    let additive: AdditiveEntry?

    var id: String { code }
}

private func additiveDisplayItems(for tags: [String]?) -> [AdditiveDisplayItem] {
    var seen = Set<String>()
    return (tags ?? []).compactMap { tag in
        guard let code = cleanFoodFactsLabel(tag)?.uppercased(), seen.insert(code).inserted else {
            return nil
        }
        return AdditiveDisplayItem(code: code, additive: additiveEntry(for: code))
    }
}

private struct AdditiveChipView: View {
    let item: AdditiveDisplayItem
    let highlighted: Bool

    var body: some View {
        let name = item.additive?.info.commonName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = name.flatMap { $0.isEmpty ? nil : "\(item.code) · \($0)" } ?? item.code
        let colors = highlighted
            ? AdditiveBadgeColors(background: Color("AccentColor").opacity(0.18), content: Color("AccentColor"))
            : item.additive.map { additiveOriginColors($0.info.origin) } ?? AdditiveBadgeColors(background: Color(.secondarySystemBackground), content: .secondary)
        Text(label)
            .appFont(.subheadline, weight: .semibold)
            .foregroundStyle(colors.content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(colors.background)
            .clipShape(Capsule())
    }
}

private struct AdditiveInfoSheet: View {
    let additive: AdditiveEntry
    @AppStorage(WatchlistPreferences.additivesKey) private var storage = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                let colors = additiveOriginColors(additive.info.origin)
                VStack(alignment: .leading, spacing: 8) {
                    Text(additive.code)
                        .appFont(.headline)
                        .foregroundStyle(colors.content)
                    Text(additive.info.commonName ?? L("additive_unknown_name"))
                        .appFont(.title2, weight: .bold)
                        .foregroundStyle(colors.content)
                    Text(additiveOriginLabel(additive.info.origin))
                        .appFont(.subheadline, weight: .semibold)
                        .foregroundStyle(colors.content)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(colors.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                if !additive.info.note.isEmpty {
                    SimpleSectionCard(title: L("additive_origin_label")) {
                        Text(additive.info.note)
                    }
                }
                let codes = WatchlistPreferences.decode(storage)
                let code = normalizeWatchedAdditive(additive.code)
                let watched = codes.map(normalizeWatchedAdditive).contains(code)
                Button {
                    storage = WatchlistPreferences.encode(codes + [code])
                } label: {
                    Label(L(watched ? "ingredients_watched" : "ingredients_watch"),
                          systemImage: watched ? "checkmark" : "plus")
                }
                .buttonStyle(.bordered)
                .disabled(watched)
            }
            .padding()
        }
        .presentationDetents([.medium, .large])
    }
}

func additiveOriginLabel(_ origin: AdditiveOrigin) -> String {
    switch origin {
    case .animal:
        return L("additive_origin_animal")
    case .plant:
        return L("additive_origin_plant")
    case .synthetic:
        return L("additive_origin_synthetic")
    case .uncertain:
        return L("additive_origin_uncertain")
    case .unknown:
        return L("additive_origin_no_data")
    }
}

private func additiveOriginColors(_ origin: AdditiveOrigin) -> AdditiveBadgeColors {
    switch origin {
    case .animal:
        return AdditiveBadgeColors(background: Color(red: 1.0, green: 0.92, blue: 0.93), content: Color(red: 0.78, green: 0.15, blue: 0.16))
    case .plant:
        return AdditiveBadgeColors(background: Color(red: 0.91, green: 0.96, blue: 0.91), content: Color(red: 0.18, green: 0.49, blue: 0.20))
    case .synthetic:
        return AdditiveBadgeColors(background: Color(red: 0.89, green: 0.95, blue: 0.99), content: Color(red: 0.08, green: 0.39, blue: 0.74))
    case .uncertain:
        return AdditiveBadgeColors(background: Color(red: 1.0, green: 0.95, blue: 0.88), content: Color(red: 0.70, green: 0.42, blue: 0.00))
    case .unknown:
        return AdditiveBadgeColors(background: Color(red: 0.91, green: 0.91, blue: 0.93), content: Color(red: 0.28, green: 0.34, blue: 0.45))
    }
}

private struct AdditiveBadgeColors {
    let background: Color
    let content: Color
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

func shareVerdictLabel(for status: VeganStatus) -> String {
    switch status {
    case .vegan:
        return L("share_verdict_apto")
    case .notVegan:
        return L("share_verdict_no_apto")
    case .maybe:
        return L("share_verdict_dudoso")
    case .unknown:
        return L("share_verdict_sin_datos")
    }
}
