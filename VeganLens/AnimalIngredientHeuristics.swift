import Foundation

enum AnimalLexemeMatchMode {
    case tokenExact
    case tokenPrefix
    case tokenContains
}

private let rawAnimalLexemeCatalog: Set<String> = Set(lexicon("animalLexemes"))

private let exactAnimalLexemes = Set(lexicon("exactAnimalLexemes"))
private let prefixAnimalLexemes = Set(lexicon("prefixAnimalLexemes"))

let animalLexemeModes = rawAnimalLexemeCatalog.reduce(into: [String: AnimalLexemeMatchMode]()) {
    if exactAnimalLexemes.contains($1) {
        $0[$1] = .tokenExact
    } else if prefixAnimalLexemes.contains($1) {
        $0[$1] = .tokenPrefix
    } else {
        $0[$1] = .tokenContains
    }
}

let ambiguousAnimalLexemes: Set<String> = Set(lexicon("ambiguousAnimalLexemes"))

let flavourDescriptors: Set<String> = Set(lexicon("flavourDescriptors"))

let flavourableAnimalLexemes: Set<String> = Set(lexicon("flavourableAnimalLexemes"))

let degradableDairyLexemes: Set<String> = ambiguousAnimalLexemes.union(lexicon("extraDegradableDairyLexemes"))

let plantQualifiers = lexicon("plantQualifiers")

let eggTokens: Set<String> = Set(lexicon("eggTokens"))

private let traceWarningMarkers = lexicon("traceWarningMarkers")

func detectAnimalIngredients(_ text: String) -> [String] {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

    var results: [String] = []
    var seen = Set<String>()
    let textWithoutMarkup = cleanFoodFactsMarkup(text)
    for sentence in textWithoutMarkup.components(separatedBy: CharacterSet(charactersIn: ".!\n")) {
        for segment in sentence.components(separatedBy: CharacterSet(charactersIn: ",;()/")) {
            let norm = normalizeIngredientSegment(segment)
            if traceWarningMarkers.contains(where: { norm.contains($0) }) { break }
            guard containsAnimalIngredient(segment),
                  let cleaned = cleanFoodFactsLabel(segment),
                  seen.insert(cleaned).inserted else {
                continue
            }
            results.append(cleaned)
        }
    }
    return results
}

func ingredientSegments(_ text: String) -> [String] {
    cleanFoodFactsMarkup(text)
        .components(separatedBy: CharacterSet(charactersIn: ".!\n"))
        .flatMap { sentence in
            sentence.components(separatedBy: CharacterSet(charactersIn: ",;()/"))
        }
}

func containsTraceWarning(_ segment: String) -> Bool {
    traceWarningMarkers.contains { normalizeIngredientSegment(segment).contains($0) }
}

func containsAnimalIngredient(_ segment: String) -> Bool {
    let normalized = normalizeIngredientSegment(segment)
    if containsDoubtfulFlavourIngredient(segment) { return false }
    let hasUnambiguousMatch = animalLexemeModes.contains { entry in
        !ambiguousAnimalLexemes.contains(entry.key) &&
            matchesAnimalLexeme(entry.key, mode: entry.value, normalized: normalized)
    }
    let hasAmbiguousMatch = animalLexemeModes.contains { entry in
        ambiguousAnimalLexemes.contains(entry.key) &&
            matchesAnimalLexeme(entry.key, mode: entry.value, normalized: normalized)
    } &&
        !plantQualifiers.contains { normalized.contains($0) }
    let tokens = ingredientTokens(normalized)
    let hasEggToken = tokens.contains { eggTokens.contains($0) }
    return hasUnambiguousMatch || hasAmbiguousMatch || hasEggToken
}

func containsDoubtfulFlavourIngredient(_ segment: String) -> Bool {
    guard !containsTraceWarning(segment) else { return false }
    let normalized = normalizeIngredientSegment(segment)
    guard !plantQualifiers.contains(where: { normalized.contains($0) }) else { return false }
    let tokens = ingredientTokens(normalized)
    let descriptorIndices = tokens.indices.filter { isFlavourDescriptor(tokens[$0]) }
    guard !descriptorIndices.isEmpty else { return false }
    let matchedAnimalLexemes = animalLexemeModes.filter { entry in
        matchesAnimalLexeme(entry.key, mode: entry.value, normalized: normalized)
    }
    let hasEggToken = tokens.contains { eggTokens.contains($0) }
    return !matchedAnimalLexemes.isEmpty &&
        matchedAnimalLexemes.allSatisfy { entry in
            degradableDairyLexemes.contains(entry.key) ||
                isFlavourTarget(entry.key, mode: entry.value, tokens: tokens, descriptorIndices: descriptorIndices)
        } &&
        !hasEggToken
}

private func isFlavourDescriptor(_ token: String) -> Bool {
    flavourDescriptors.contains { descriptor in
        token.hasPrefix(descriptor) || (descriptor == "aroma" && token.hasSuffix(descriptor))
    }
}

private func isFlavourTarget(
    _ lexeme: String,
    mode: AnimalLexemeMatchMode,
    tokens: [String],
    descriptorIndices: [Int]
) -> Bool {
    guard flavourableAnimalLexemes.contains(lexeme), let firstDescriptor = descriptorIndices.first else {
        return false
    }
    return tokens.indices.contains { index in
        matchesAnimalLexeme(lexeme, mode: mode, normalized: tokens[index]) &&
            (index >= firstDescriptor || descriptorIndices.contains(index + 1))
    }
}

func detectDoubtfulFlavourIngredients(_ text: String) -> [String] {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

    var results: [String] = []
    var seen = Set<String>()
    let textWithoutMarkup = cleanFoodFactsMarkup(text)
    for sentence in textWithoutMarkup.components(separatedBy: CharacterSet(charactersIn: ".!\n")) {
        for segment in sentence.components(separatedBy: CharacterSet(charactersIn: ",;()/")) {
            if containsTraceWarning(segment) { break }
            guard containsDoubtfulFlavourIngredient(segment),
                  let cleaned = cleanFoodFactsLabel(segment),
                  seen.insert(cleaned).inserted else {
                continue
            }
            results.append(cleaned)
        }
    }
    return results
}

func ingredientTokens(_ normalized: String) -> [String] {
    normalized.components(separatedBy: CharacterSet.alphanumerics.inverted)
        .filter { !$0.isEmpty }
}

func matchesAnimalLexeme(
    _ lexeme: String,
    mode: AnimalLexemeMatchMode,
    normalized: String
) -> Bool {
    if lexeme.contains(" ") {
        return normalized == lexeme ||
            normalized.hasPrefix("\(lexeme) ") ||
            normalized.hasSuffix(" \(lexeme)") ||
            normalized.contains(" \(lexeme) ")
    }
    return ingredientTokens(normalized).contains { token in
        switch mode {
        case .tokenExact: return token == lexeme
        case .tokenPrefix: return token.hasPrefix(lexeme)
        case .tokenContains: return token.contains(lexeme)
        }
    }
}

func normalizeIngredientSegment(_ segment: String) -> String {
    segment
        .lowercased()
        .folding(options: .diacriticInsensitive, locale: Locale(identifier: "en"))
        .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}
