import SwiftUI
import SwiftData

private let lastPortadaCharacterKey = "last_portada_character"
private let lastPortadaTipKey = "last_portada_tip"

private enum PortadaSession {
    static var hasShown = false
}

struct RootView: View {
    @ObservedObject var quickActionRouter: QuickActionRouter
    @Environment(\.modelContext) private var modelContext
    @State private var path = NavigationPath()
    @State private var libraryPath = NavigationPath()
    @State private var shoppingPath = NavigationPath()
    @State private var settingsPath = NavigationPath()
    @State private var selectedTab = MainTab.scan
    @State private var libraryShowsFavorites = false

    @State private var scannerRunning = false
    @StateObject private var chainSession = ChainScanSession()
    @State private var chainScanService = OpenFactsService()
    @State private var chainScanQueue: ChainScanQueue?
    @State private var contributionProduct: Product?
    @Environment(\.dynamicTypeSize) private var systemTextSize
    @AppStorage(AppTheme.storageKey) private var theme = AppTheme.system
    @AppStorage("chain_scanning_enabled") private var chainScanningEnabled = false
    @AppStorage("onboarding_seen") private var onboardingSeen = false
    @AppStorage(AccessibilityPreferences.textSizeKey) private var textSize = AccessibilityTextSize.normal.rawValue
    @AppStorage(AccessibilityPreferences.highLegibilityFontKey) private var highLegibilityFont = false
    @State private var showingOnboarding = false
    @State private var showingPortada = false
    @State private var portadaCharacter: String?
    @State private var portadaTipIndex: Int?

    private func resetToScanner() {
        path = NavigationPath()
        selectedTab = .scan
        scannerRunning = !showingPortada
        showingOnboarding = false
    }

    var body: some View {
        styledContent
            .onAppear(perform: handleAppear)
            .onChange(of: path.count) { _, _ in updateScannerRunning() }
            .onChange(of: selectedTab) { _, _ in updateScannerRunning() }
            .onChange(of: quickActionRouter.requestID) { resetToScanner() }
            .onOpenURL(perform: handleOpenURL)
    }

    private var styledContent: some View {
        let size = AccessibilityTextSize(rawValue: textSize) ?? .normal
        return appContent
            .environment(\.dynamicTypeSize, size == .normal ? systemTextSize : size.dynamicTypeSize)
            .environment(\.highLegibilityFont, highLegibilityFont)
            .preferredColorScheme(theme.colorScheme)
    }

    private func updateScannerRunning() {
        scannerRunning = !showingPortada && !showingOnboarding && selectedTab == .scan && path.isEmpty
    }

    private func handleAppear() {
        configureChainScanQueue()
        let didShowPortada = showPortadaIfNeeded()
        if quickActionRouter.requestID > 0 {
            resetToScanner()
            scannerRunning = !didShowPortada
        } else if !didShowPortada && !onboardingSeen {
            showingOnboarding = true
            scannerRunning = false
        } else if !didShowPortada {
            scannerRunning = true
        }
    }

    private func handleOpenURL(_ url: URL) {
        guard url.scheme == "vcheck",
              url.host == "scan" || url.path == "/scan" else {
            return
        }
        resetToScanner()
    }

    private var appContent: some View {
        ZStack {
            navigationContent

            if showingPortada, let portadaCharacter, let portadaTipIndex {
                PortadaSplashView(
                    character: portadaCharacter,
                    tipIndex: portadaTipIndex,
                    onDismiss: dismissPortada
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showingPortada)
    }

    private func showPortadaIfNeeded() -> Bool {
        guard !PortadaSession.hasShown else {
            return false
        }

        PortadaSession.hasShown = true
        let previousCharacter = UserDefaults.standard.string(forKey: lastPortadaCharacterKey)
        let previousTip = UserDefaults.standard.object(forKey: lastPortadaTipKey) as? Int
        let selectedCharacter = selectPortadaCharacter(previous: previousCharacter)
        let selectedTip = selectPortadaTip(previous: previousTip)
        UserDefaults.standard.set(selectedCharacter, forKey: lastPortadaCharacterKey)
        UserDefaults.standard.set(selectedTip, forKey: lastPortadaTipKey)
        portadaCharacter = selectedCharacter
        portadaTipIndex = selectedTip
        showingPortada = true
        scannerRunning = false
        return true
    }

    private func dismissPortada() {
        showingPortada = false
        scannerRunning = selectedTab == .scan && path.isEmpty
        if quickActionRouter.requestID == 0 && !onboardingSeen {
            showingOnboarding = true
            scannerRunning = false
        }
    }

    private var navigationContent: some View {
        TabView(selection: $selectedTab) {
            scanTab
            libraryTab
            shoppingTab
            settingsTab
        }
    }

    private var scanTab: some View {
        NavigationStack(path: $path) {
            ScannerView(
                isScannerRunning: $scannerRunning,
                chainScanningEnabled: $chainScanningEnabled,
                chainSession: chainSession,
                onDetectedBarcode: { barcode in
                    scannerRunning = false
                    path.append(Route.result(barcode))
                },
                onChainDetected: resolveChainScan,
                onChainRetry: retryChainScan,
                onChainClear: chainSession.clear,
                onChainEntrySelected: { barcode in
                    scannerRunning = false
                    path.append(Route.result(barcode))
                },
                onPhotoAnalysis: {
                    scannerRunning = false
                    path.append(Route.photoOCR)
                },
                onDishPhoto: {
                    scannerRunning = false
                    path.append(Route.dishPhoto)
                }
            )
            .accessibilityIdentifier("main-scanner-screen")
            .navigationTitle(L("app_name"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarItems }
            .sheet(isPresented: $showingOnboarding, onDismiss: {
                onboardingSeen = true
                scannerRunning = path.isEmpty
            }) {
                OnboardingView {
                    showingOnboarding = false
                }
            }
            .navigationDestination(for: Route.self) { route in
                destination(route, path: $path)
            }
        }
        .tabItem { Label(L("nav_scan"), systemImage: "barcode.viewfinder") }
        .tag(MainTab.scan)
    }

    private var libraryTab: some View {

            NavigationStack(path: $libraryPath) {
                libraryRoot
                    .navigationDestination(for: Route.self) { route in
                        destination(route, path: $libraryPath)
                    }
            }
            .tabItem { Label(L("nav_library"), systemImage: "books.vertical") }
            .tag(MainTab.library)
    }

    private var shoppingTab: some View {

            NavigationStack(path: $shoppingPath) {
                ShoppingListScreen { barcode in
                    shoppingPath.append(Route.result(barcode))
                }
                .navigationDestination(for: Route.self) { route in
                    destination(route, path: $shoppingPath)
                }
            }
            .tabItem { Label(L("nav_shopping"), systemImage: "cart") }
            .tag(MainTab.shopping)
    }

    private var settingsTab: some View {

            NavigationStack(path: $settingsPath) {
                SettingsView()
                    .navigationDestination(for: Route.self) { route in
                        destination(route, path: $settingsPath)
                    }
            }
            .tabItem { Label(L("nav_settings"), systemImage: "gearshape") }
            .tag(MainTab.settings)
    }

    private var libraryRoot: some View {
        VStack(spacing: 0) {
            Picker(L("nav_library"), selection: $libraryShowsFavorites) {
                Text(L("history_action")).tag(false)
                Text(L("favorites_title")).tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .accessibilityIdentifier("library-picker")

            if libraryShowsFavorites {
                FavoritesScreen(
                    onSelectBarcode: { barcode in libraryPath.append(Route.result(barcode)) },
                    onScanProduct: { selectedTab = .scan },
                    onOpenShoppingList: { selectedTab = .shopping }
                )
            } else {
                HistoryView(
                    onSelectBarcode: { barcode in libraryPath.append(Route.result(barcode)) },
                    onScanProduct: { selectedTab = .scan }
                )
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: Route, path: Binding<NavigationPath>) -> some View {
                switch route {
            case .history:
                HistoryView(
                    onSelectBarcode: { barcode in
                        path.wrappedValue.append(Route.result(barcode))
                    },
                    onScanProduct: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    }
                )
            case .favorites:
                FavoritesScreen(
                    onSelectBarcode: { barcode in
                        path.wrappedValue.append(Route.result(barcode))
                    },
                    onScanProduct: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    },
                    onOpenShoppingList: {
                        path.wrappedValue.append(Route.shoppingList)
                    }
                )
            case .shoppingList:
                ShoppingListScreen { barcode in
                    path.wrappedValue.append(Route.result(barcode))
                }
            case .search:
                SearchScreen { barcode in
                    path.wrappedValue.append(Route.result(barcode))
                }
            case .profile:
                ProfileScreen()
            case .settings:
                SettingsView()
            case .result(let barcode):
                ScanResultRouter(barcode: barcode) {
                    ResultView(
                        barcode: barcode,
                        onPhotoAnalysis: { path.wrappedValue.append(Route.photoOCR) },
                        onContribute: { contributionBarcode, product, source in
                            contributionProduct = product
                            path.wrappedValue.append(Route.contribution(contributionBarcode, source?.rawValue))
                        },
                        onSelectBarcode: { alternativeBarcode in
                            path.wrappedValue.append(Route.result(alternativeBarcode))
                        },
                        onBack: {
                            if !path.wrappedValue.isEmpty {
                                path.wrappedValue.removeLast()
                            }
                        }
                    )
                }
            case .contribution(let barcode, let sourceName):
                ContributionView(
                    barcode: barcode,
                    initialSource: sourceName.flatMap(ProductSource.init(rawValue:)),
                    product: contributionProduct,
                    onBack: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    }
                )
            case .photoOCR:
                PhotoIngredientOCRView(
                    onTextRecognized: { text in
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                        path.wrappedValue.append(Route.photoResult(text))
                    },
                    onBack: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    }
                )
            case .photoResult(let text):
                PhotoIngredientResultView(
                    initialText: text,
                    onBack: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    }
                )
            case .dishPhoto:
                DishPhotoView(
                    onBack: {
                        if !path.wrappedValue.isEmpty {
                            path.wrappedValue.removeLast()
                        }
                    }
                )
            }
    }

    private func resolveChainScan(_ barcode: String) {
        let queue = configureChainScanQueue()
        Task {
            await queue.enqueue(barcode)
        }
    }

    private func retryChainScan(_ barcode: String) {
        chainSession.retry(barcode: barcode)
        resolveChainScan(barcode)
    }

    @discardableResult
    private func configureChainScanQueue() -> ChainScanQueue {
        if let chainScanQueue {
            return chainScanQueue
        }
        let service = chainScanService
        let session = chainSession
        let context = modelContext
        let queue = ChainScanQueue { barcode in
            await Self.processChainScan(
                barcode,
                service: service,
                session: session,
                context: context
            )
        }
        chainScanQueue = queue
        return queue
    }

    @MainActor
    private static func processChainScan(
        _ barcode: String,
        service: OpenFactsService,
        session: ChainScanSession,
        context: ModelContext
    ) async {
        var result = await service.fetchProduct(barcode: barcode)
        if case .error = result {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            result = await service.fetchProduct(barcode: barcode)
        }

        switch result {
        case .success(let fetched):
            let analysis = analyzeVegan(fetched.product)
            saveScanRecord(
                barcode: barcode,
                product: fetched.product,
                source: fetched.source,
                verdict: analysis.status,
                in: context
            )
            session.update(
                barcode: barcode,
                productName: fetched.product.productName,
                verdict: analysis.status,
                state: .done
            )
        case .notFound:
            session.update(barcode: barcode, productName: nil, verdict: .unknown, state: .done)
        case .error:
            session.update(
                barcode: barcode,
                productName: nil,
                verdict: nil,
                state: .error
            )
        }
    }

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                path.append(Route.search)
            } label: {
                Image(systemName: "magnifyingglass")
            }
            .accessibilityLabel(L("search_action"))
            .accessibilityIdentifier("search-button")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                path.append(Route.profile)
            } label: {
                Image(systemName: "person.circle")
            }
            .accessibilityLabel(L("profile_action"))
            .accessibilityIdentifier("profile-button")
        }
    }
}

private enum MainTab: Hashable {
    case scan
    case library
    case shopping
    case settings
}

private enum Route: Hashable {
    case history
    case favorites
    case shoppingList
    case search
    case profile
    case settings
    case result(String)
    case contribution(String, String?)
    case photoOCR
    case photoResult(String)
    case dishPhoto
}
