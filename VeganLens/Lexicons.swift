import Foundation

private final class LexiconsBundleToken {}

private let lexiconsCatalog: [String: Any] = {
    guard let url = Bundle(for: LexiconsBundleToken.self).url(forResource: "lexicons", withExtension: "json"),
          let data = try? Data(contentsOf: url),
          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        fatalError("Missing or invalid lexicons.json")
    }
    return object
}()

/// Term list `name` from the shared lexicons.json (synced from ralvarezmar/veganlens-config).
func lexicon(_ name: String) -> [String] {
    guard let terms = lexiconsCatalog[name] as? [String] else { fatalError("Missing lexicon \(name)") }
    return terms
}

func lexiconGroups(_ name: String) -> [[String]] {
    guard let groups = lexiconsCatalog[name] as? [[String]] else { fatalError("Missing lexicon \(name)") }
    return groups
}
