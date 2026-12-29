import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @AppStorage(ScannerPreferences.simpleResultsKey) private var simpleResults = false
    @AppStorage(AllergenPreferences.selectedKeysKey) private var selectedAllergenStorage = ""
    @State private var showingMascotGallery = false
    @State private var versionTapCount = 0
    @State private var lastVersionTap: Date?
    private let privacyURL = URL(string: "https://ralvarezmar.github.io/veganIOS/")!

    var body: some View {
        List {
            Section(L("settings_allergens_section")) {
                NavigationLink {
                    ProfileScreen()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        SettingsLabel("allergen_profile_title", "allergens", .green)
                        Text(allergenSummary)
                            .appFont(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                .accessibilityIdentifier("settings-profile-row")
            }
            Section {
                NavigationLink {
                    ScannerSettingsView()
                } label: {
                    LabeledContent {
                        Text(L(simpleResults ? "result_mode_simple" : "result_mode_detailed"))
                    } label: {
                        SettingsLabel("settings_scanner", "barcode.viewfinder", .blue)
                    }
                }
                .accessibilityIdentifier("settings-scanner-row")
            }
            Section(L("settings_wellbeing")) {
                NavigationLink {
                    ReminderSettingsView()
                } label: {
                    SettingsLabel("settings_reminders", "bell.fill", .orange)
                }
                .accessibilityIdentifier("settings-reminders-row")
            }
            Section(L("settings_tools")) {
                NavigationLink {
                    StatsScreen()
                } label: {
                    SettingsLabel("stats_action", "chart.bar.fill", .teal)
                }
                .accessibilityIdentifier("stats-row")
                NavigationLink {
                    GlossaryScreen()
                } label: {
                    SettingsLabel("glossary_action", "book.fill", .brown)
                }
                .accessibilityIdentifier("glossary-row")
            }
            Section {
                NavigationLink {
                    AppearanceSettingsView()
                } label: {
                    SettingsLabel("settings_appearance", "accessibility", .purple)
                }
                .accessibilityIdentifier("settings-appearance-row")
            }
            Section(L("settings_data")) {
                NavigationLink {
                    BackupSettingsView()
                } label: {
                    SettingsLabel("backup_section_title", "externaldrive.fill", .blue)
                }
                .accessibilityIdentifier("settings-backup-row")
                NavigationLink {
                    StorageSettingsView()
                } label: {
                    SettingsLabel("settings_storage", "internaldrive.fill", .gray)
                }
                .accessibilityIdentifier("settings-storage-row")
            }
            Section {
                NavigationLink {
                    AboutVeganLensView(version: versionText)
                } label: {
                    SettingsLabel("settings_about", "info.circle.fill", .green)
                }
                .accessibilityIdentifier("settings-about-row")
                Link(destination: privacyURL) {
                    HStack {
                        SettingsLabel("privacy_policy_title", "hand.raised.fill", .blue)
                        Spacer()
                        Image(systemName: "arrow.up.right").foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("privacy-policy-row")
            } header: {
                Text(L("settings_information"))
            } footer: {
                Text(versionText)
                    .appFont(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .multilineTextAlignment(.center)
                    .contentShape(Rectangle())
                    .accessibilityIdentifier("mascot-gallery-version")
                    .onTapGesture(perform: registerVersionTap)
            }
        }
        .navigationTitle(L("settings_title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingMascotGallery) { MascotGalleryView() }
    }

    private var allergenSummary: String {
        let keys = AllergenPreferences.decodeSelectedKeys(selectedAllergenStorage)
        let names = AllergenCatalog.options.filter { keys.contains($0.key) }.map { L($0.labelKey) }
        return names.isEmpty ? L("allergen_summary_none") : LF("allergen_summary_watching", names.formatted(.list(type: .and)))
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        let build = info["CFBundleVersion"] as? String ?? "?"
        return LF("gallery_version", L("app_name"), version, build)
    }

    private func registerVersionTap() {
        let now = Date()
        if let lastVersionTap, now.timeIntervalSince(lastVersionTap) > 2 {
            versionTapCount = 0
        }
        versionTapCount += 1
        lastVersionTap = now
        if versionTapCount == 7 {
            versionTapCount = 0
            lastVersionTap = nil
            showingMascotGallery = true
        }
    }
}

private struct SettingsLabel: View {
    let title: String
    let symbol: String
    let color: Color

    init(_ title: String, _ symbol: String, _ color: Color) {
        self.title = title
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Label {
            Text(L(title)).appFont(.body).foregroundStyle(.primary)
        } icon: {
            Image(systemName: symbol)
                .appIconFont(size: 16, weight: .semibold)
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
        }
    }
}

private struct ScannerSettingsView: View {
    @AppStorage(ScannerPreferences.hapticsEnabledKey) private var haptics = true
    @AppStorage(ScannerPreferences.soundEnabledKey) private var sound = false
    @AppStorage("chain_scanning_enabled") private var continuous = false
    @AppStorage(ScannerPreferences.simpleResultsKey) private var simpleResults = false
    @AppStorage(ScannerPreferences.alternativesEnabledKey) private var alternatives = true

    var body: some View {
        Form {
            Section {
                Toggle(L("scanner_haptics_title"), isOn: $haptics)
                Toggle(L("scanner_sound_title"), isOn: $sound)
            } header: {
                Text(L("scanner_feedback_title"))
            } footer: {
                Text(L("scanner_feedback_description"))
            }
            Section {
                Toggle(L("settings_continuous"), isOn: $continuous)
                Toggle(L("settings_alternatives"), isOn: $alternatives)
                    .accessibilityIdentifier("settings-alternatives-toggle")
            }
            Section {
                Picker(L("result_mode"), selection: $simpleResults) {
                    Text(L("result_mode_simple")).tag(true)
                    Text(L("result_mode_detailed")).tag(false)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("result-mode-picker")
            } header: {
                Text(L("result_mode"))
            } footer: {
                Text(L("result_mode_hint"))
            }
            Section(L("settings_preview")) {
                VerdictChip(status: .vegan)
                Label(L("ingredients_title"), systemImage: "list.bullet")
                if !simpleResults {
                    Label(L("additives_title"), systemImage: "drop")
                }
                Label(L("allergens_title"), systemImage: "exclamationmark.triangle")
                if !simpleResults {
                    Label(L("product_scores_title"), systemImage: "chart.bar")
                    Label(L("nutrition_title"), systemImage: "chart.pie")
                }
            }
        }
        .navigationTitle(L("settings_scanner"))
    }
}

private struct AppearanceSettingsView: View {
    @AppStorage(AppTheme.storageKey) private var theme = AppTheme.system
    @AppStorage(AccessibilityPreferences.colorblindPaletteKey) private var colorblindSafePalette = false
    @AppStorage(AccessibilityPreferences.textSizeKey) private var textSize = AccessibilityTextSize.normal.rawValue
    @AppStorage(AccessibilityPreferences.highLegibilityFontKey) private var highLegibilityFont = false

    var body: some View {
        Form {
            Picker(L("settings_theme"), selection: $theme) {
                Text(L("settings_system")).tag(AppTheme.system)
                Text(L("settings_light")).tag(AppTheme.light)
                Text(L("settings_dark")).tag(AppTheme.dark)
            }
            .accessibilityIdentifier("settings-theme-picker")
            Section {
                Picker(L("accessibility_text_size_title"), selection: $textSize) {
                    Text(L("accessibility_text_size_normal")).tag(AccessibilityTextSize.normal.rawValue)
                    Text(L("accessibility_text_size_large")).tag(AccessibilityTextSize.large.rawValue)
                    Text(L("accessibility_text_size_extra_large")).tag(AccessibilityTextSize.extraLarge.rawValue)
                }
                .accessibilityIdentifier("accessibility-text-size-picker")
                Toggle(L("accessibility_font_title"), isOn: $highLegibilityFont)
                    .accessibilityIdentifier("accessibility-font-toggle")
                Toggle(L("accessibility_colorblind_title"), isOn: $colorblindSafePalette)
                    .accessibilityIdentifier("accessibility-colorblind-toggle")
            } header: {
                Text(L("accessibility_title"))
            } footer: {
                Text(L("accessibility_description"))
            }
            Section(L("settings_preview")) {
                ForEach([VeganStatus.vegan, .maybe, .notVegan, .unknown], id: \.self) { status in
                    Label(verdictLabel(for: status), systemImage: verdictSymbol(for: status))
                        .appFont(.body, weight: .semibold)
                        .foregroundStyle(veganVerdictColor(for: status, colorblindSafe: colorblindSafePalette))
                }
            }
        }
        .navigationTitle(L("settings_appearance"))
    }
}

private struct BackupSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("backup_last_export") private var lastExport = 0.0
    @State private var showingBackupExporter = false
    @State private var showingBackupImporter = false
    @State private var backupDocument: BackupDocument?
    @State private var backupStatus: String?

    var body: some View {
        Form {
            if lastExport > 0 {
                LabeledContent(L("settings_last_export"), value: Date(timeIntervalSince1970: lastExport).formatted(date: .abbreviated, time: .shortened))
            }
            Section {
                Button(action: exportBackup) {
                    Label(L("backup_export"), systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("backup-export-row")
                Button { showingBackupImporter = true } label: {
                    Label(L("backup_import"), systemImage: "square.and.arrow.down")
                }
                .accessibilityIdentifier("backup-import-row")
                if let backupStatus {
                    Text(backupStatus).appFont(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text(L("backup_description"))
            }
        }
        .navigationTitle(L("backup_section_title"))
        .fileImporter(isPresented: $showingBackupImporter, allowedContentTypes: [.json]) { result in
            handleBackupImport(result)
        }
        .fileExporter(
            isPresented: $showingBackupExporter,
            document: backupDocument,
            contentType: .json,
            defaultFilename: "veganlens-backup"
        ) { result in
            if case .success = result {
                lastExport = Date().timeIntervalSince1970
                backupStatus = L("backup_export_done")
            } else {
                backupStatus = L("backup_error")
            }
            backupDocument = nil
        }
    }

    private func exportBackup() {
        do {
            backupDocument = BackupDocument(data: try makeBackupData(context: modelContext))
            showingBackupExporter = true
        } catch {
            backupStatus = L("backup_error")
        }
    }

    private func handleBackupImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing { url.stopAccessingSecurityScopedResource() }
            }
            let plan = try importBackup(try Data(contentsOf: url), context: modelContext)
            backupStatus = LF("backup_import_done", plan.historyCount, plan.favoritesToInsert.count, plan.shoppingToInsert.count)
        } catch {
            backupStatus = L("backup_error")
        }
    }
}

private struct StorageSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var products: [CachedProduct]
    @State private var confirmingClear = false
    @State private var showingError = false

    var body: some View {
        Form {
            Section(L("cache_section_title")) {
                LabeledContent(L("settings_cache_count"), value: products.count.formatted())
                let bytes = products.reduce(Int64(0)) { $0 + Int64($1.productData.count) }
                LabeledContent(L("settings_cache_size"), value: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))
            }
            Section {
                Button(role: .destructive) { confirmingClear = true } label: {
                    Label(L("clear_cache"), systemImage: "trash")
                }
                .disabled(products.isEmpty)
                .confirmationDialog(L("clear_cache_confirmation"), isPresented: $confirmingClear, titleVisibility: .visible) {
                    Button(L("clear_cache"), role: .destructive, action: clearCache)
                    Button(L("cancel"), role: .cancel) {}
                }
            } footer: {
                Text(L("settings_cache_hint"))
            }
        }
        .navigationTitle(L("settings_storage"))
        .alert(L("settings_cache_error"), isPresented: $showingError) {
            Button(L("done"), role: .cancel) {}
        }
    }

    private func clearCache() {
        let context = ModelContext(modelContext.container)
        do {
            let cachedProducts = try context.fetch(FetchDescriptor<CachedProduct>())
            cachedProducts.forEach(context.delete)
            try context.save()
        } catch {
            context.rollback()
            showingError = true
        }
    }
}

private struct AboutVeganLensView: View {
    let version: String

    var body: some View {
        List {
            VStack(spacing: 10) {
                Image("logo_veganlens")
                    .resizable().scaledToFit().frame(height: 84)
                    .accessibilityHidden(true)
                Text(version).appFont(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Section(L("settings_how")) { Text(L("settings_how_body")) }
            Section(L("settings_sources")) {
                Text(L("settings_sources_body"))
                ForEach(ProductSource.allCases, id: \.self) { source in
                    Text(source.displayName).foregroundStyle(.secondary)
                }
            }
            Section(L("credits_title")) {
                Text(L("credits_body")).accessibilityIdentifier("credits-row")
            }
        }
        .navigationTitle(L("settings_about"))
    }
}
