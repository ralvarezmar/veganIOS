import Foundation
import Combine

actor ChainScanQueue {
    private var pending: [String] = []
    private var draining = false
    private let gapNanoseconds: UInt64
    private let handler: @MainActor @Sendable (String) async -> Void

    init(
        gapNanoseconds: UInt64 = 350_000_000,
        handler: @escaping @MainActor @Sendable (String) async -> Void
    ) {
        self.gapNanoseconds = gapNanoseconds
        self.handler = handler
    }

    func enqueue(_ barcode: String) {
        pending.append(barcode)
        guard !draining else { return }
        draining = true
        Task { await drain() }
    }

    private func drain() async {
        while !pending.isEmpty {
            let barcode = pending.removeFirst()
            await handler(barcode)
            try? await Task.sleep(nanoseconds: gapNanoseconds)
        }
        draining = false
    }
}

enum ChainScanState: Equatable {
    case loading
    case done
    case error
}

struct ChainScanEntry: Identifiable, Equatable {
    let barcode: String
    var productName: String?
    var verdict: VeganStatus?
    var state: ChainScanState
    let addedAt: Date

    var id: String { barcode }

    var needsReview: Bool {
        state == .done && (verdict == .maybe || (verdict ?? .unknown) == .unknown)
    }

    var needsAlternatives: Bool { state == .done && verdict == .notVegan }
}

@MainActor
final class ChainScanSession: ObservableObject {
    static let maxVisibleEntries = 10
    static let duplicateWindow: TimeInterval = 3

    @Published private(set) var sessionEntries: [ChainScanEntry] = []
    var entries: [ChainScanEntry] { Array(sessionEntries.prefix(Self.maxVisibleEntries)) }
    private var lastAcceptedAt: [String: Date] = [:]

    @discardableResult
    func register(barcode: String, now: Date = Date()) -> Bool {
        if let lastAccepted = lastAcceptedAt[barcode],
           now.timeIntervalSince(lastAccepted) < Self.duplicateWindow {
            return false
        }

        lastAcceptedAt[barcode] = now
        sessionEntries.removeAll { $0.barcode == barcode }
        sessionEntries.insert(
            ChainScanEntry(
                barcode: barcode,
                productName: nil,
                verdict: nil,
                state: .loading,
                addedAt: now
            ),
            at: 0
        )
        return true
    }

    func update(
        barcode: String,
        productName: String?,
        verdict: VeganStatus?,
        state: ChainScanState
    ) {
        guard let index = sessionEntries.firstIndex(where: { $0.barcode == barcode }) else { return }
        var entry = sessionEntries[index]
        entry.productName = productName
        entry.verdict = verdict
        entry.state = state
        sessionEntries[index] = entry
    }

    func retry(barcode: String) {
        update(barcode: barcode, productName: nil, verdict: nil, state: .loading)
    }

    func clear() {
        sessionEntries.removeAll()
        lastAcceptedAt.removeAll()
    }
}

struct ChainScanSummary: Equatable {
    let vegan: Int
    let notVegan: Int
    let maybe: Int
    let unknown: Int

    var total: Int { vegan + notVegan + maybe + unknown }
}

func summarizeChainScan(_ entries: [ChainScanEntry]) -> ChainScanSummary {
    let verdicts = entries.filter { $0.state == .done }.map { $0.verdict ?? .unknown }
    return ChainScanSummary(
        vegan: verdicts.filter { $0 == .vegan }.count,
        notVegan: verdicts.filter { $0 == .notVegan }.count,
        maybe: verdicts.filter { $0 == .maybe }.count,
        unknown: verdicts.filter { $0 == .unknown }.count
    )
}
