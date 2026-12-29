import Foundation
import SwiftData

let maxHistoryEntries = 300

struct HistoryEntryMetadata: Equatable {
    let barcode: String
    let timestamp: Date
}

func historyBarcodesToTrim(
    entries: [HistoryEntryMetadata],
    limit: Int = maxHistoryEntries
) -> Set<String> {
    guard limit >= 0 else { return Set(entries.map(\.barcode)) }
    let sorted = entries.sorted { $0.timestamp > $1.timestamp }
    return Set(sorted.dropFirst(limit).map(\.barcode))
}

@MainActor
@discardableResult
func saveScanRecord(
    barcode: String,
    product: Product,
    source: ProductSource,
    verdict: VeganStatus?,
    in modelContext: ModelContext,
    timestamp: Date = Date(),
    completeLookup: VeganAnalysis? = nil
) -> LookupChange? {
    let snapshot = completeLookup.map {
        LookupSnapshot(barcode: barcode, product: product, analysis: $0, source: source, date: timestamp)
    }
    return upsertScanRecord(
        barcode: barcode,
        productName: product.productName,
        brand: product.brands,
        imageURL: product.imageUrl,
        verdict: verdict,
        category: categoryFor(source: source, categoriesTags: product.categoriesTags),
        in: modelContext,
        timestamp: timestamp,
        snapshot: snapshot
    )
}

@discardableResult
func upsertScanRecord(
    barcode: String,
    productName: String?,
    brand: String?,
    imageURL: String?,
    verdict: VeganStatus?,
    category: ProductCategory,
    in modelContext: ModelContext,
    timestamp: Date = Date(),
    snapshot: LookupSnapshot? = nil
) -> LookupChange? {
    do {
        var change: LookupChange?
        let encoded = try snapshot.map { try JSONEncoder().encode($0) }
        let descriptor = FetchDescriptor<ScanRecord>(predicate: #Predicate { $0.barcode == barcode })
        if let existing = try modelContext.fetch(descriptor).first {
            if let snapshot {
                if let data = existing.lastLookupData,
                   let previous = try? JSONDecoder().decode(LookupSnapshot.self, from: data) {
                    change = LookupChange(before: previous, after: snapshot)
                }
                existing.lastLookupData = encoded
            }
            existing.productName = productName
            existing.brand = brand
            existing.imageURL = imageURL
            existing.timestamp = timestamp
            if let verdict {
                existing.verdict = verdict.persistedValue
            }
            existing.category = category.rawValue
        } else {
            let record = ScanRecord(
                barcode: barcode,
                productName: productName,
                brand: brand,
                imageURL: imageURL,
                timestamp: timestamp,
                verdict: verdict?.persistedValue,
                category: category.rawValue
            )
            record.lastLookupData = encoded
            modelContext.insert(record)
        }

        let entries = try modelContext.fetch(FetchDescriptor<ScanRecord>())
        let barcodesToTrim = historyBarcodesToTrim(
            entries: entries.map { HistoryEntryMetadata(barcode: $0.barcode, timestamp: $0.timestamp) }
        )
        entries
            .filter { barcodesToTrim.contains($0.barcode) }
            .forEach(modelContext.delete)
        try modelContext.save()
        return change
    } catch {
        print("No se pudo guardar el historial: \(error)")
        return nil
    }
}
