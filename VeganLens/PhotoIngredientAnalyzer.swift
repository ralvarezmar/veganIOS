import Foundation

enum PhotoVeganStatus: Equatable {
    case notVegan
    case vegan
    case review
}

enum PhotoReasonSource: Equatable {
    case animalIngredient
    case animalAdditive
    case allPlantRecognized
    case unrecognizedIngredient
    case languageNotRecognized
}

enum PhotoCulpritKind: Equatable {
    case animalIngredient
    case animalAdditive
}

struct PhotoCulprit: Equatable {
    let label: String
    let kind: PhotoCulpritKind
}

struct PhotoIngredientAnalysis: Equatable {
    let status: PhotoVeganStatus
    let reasonSource: PhotoReasonSource
    let culprits: [PhotoCulprit]
    let unrecognizedSegments: [String]
    let traceWarning: Bool
}

func analyzePhotoIngredients(
    _ text: String,
    preferredLanguage: String? = nil
) -> PhotoIngredientAnalysis {
    var animalIngredients: [String] = []
    var animalAdditives: [String] = []
    var unrecognized: [String] = []
    var recognizedIngredientCount = 0
    let section = extractPhotoIngredientSection(
        text,
        preferredLanguage: preferredLanguage ?? Locale.current.languageCode
    )
    let parts = traceParts(section.ingredientsText)
    let traceWarning = !parts.traces.isEmpty || containsTraceWarning(section.trailingText)

    for rawSegment in parts.real {
        guard let label = cleanPhotoIngredientLabel(rawSegment) else {
            continue
        }
        let additiveCodes = findPhotoAdditiveCodes(in: rawSegment)

        if !additiveCodes.isEmpty {
            var segmentRecognized = true
            var segmentHasNonPlantAdditive = false
            for code in additiveCodes {
                switch additiveEntry(for: code)?.info.origin {
                case .animal:
                    appendUnique(code, to: &animalAdditives)
                    segmentHasNonPlantAdditive = true
                case .uncertain, .unknown, nil:
                    appendUnique(code, to: &unrecognized)
                    segmentRecognized = false
                    segmentHasNonPlantAdditive = true
                case .plant, .synthetic:
                    break
                }
            }

            let withoutCodes = replacingAdditiveCodes(in: rawSegment) { _ in " " }
            let remainder = cleanPhotoIngredientLabel(withoutCodes)
            let hasKnownNonAnimalAdditive = additiveCodes.contains {
                guard let origin = additiveEntry(for: $0)?.info.origin else { return false }
                return origin == .plant || origin == .synthetic
            }
            if let remainder, containsAnimalIngredient(remainder) {
                appendUnique(remainder, to: &animalIngredients)
            } else if let remainder,
               !(segmentHasNonPlantAdditive && isPhotoFunctionDescriptorOnly(remainder)),
               !isRecognizedPhotoPlantOrNeutral(
                remainder,
                hasKnownNonAnimalAdditive: hasKnownNonAnimalAdditive
               ) {
                appendUnique(remainder, to: &unrecognized)
                segmentRecognized = false
            }
            if segmentRecognized {
                recognizedIngredientCount += 1
            }
            continue
        }

        if containsAnimalIngredient(rawSegment) {
            appendUnique(label, to: &animalIngredients)
            recognizedIngredientCount += 1
        } else if isRecognizedPhotoPlantOrNeutral(label) {
            recognizedIngredientCount += 1
        } else {
            appendUnique(label, to: &unrecognized)
        }
    }

    let culprits = animalIngredients.map {
        PhotoCulprit(label: $0, kind: .animalIngredient)
    } + animalAdditives.map {
        PhotoCulprit(label: $0, kind: .animalAdditive)
    }
    let reasonSource: PhotoReasonSource
    if !animalIngredients.isEmpty {
        reasonSource = .animalIngredient
    } else if !animalAdditives.isEmpty {
        reasonSource = .animalAdditive
    } else if !unrecognized.isEmpty || recognizedIngredientCount == 0 {
        reasonSource = !section.hasSupportedHeader &&
            !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            recognizedIngredientCount == 0
            ? .languageNotRecognized
            : .unrecognizedIngredient
    } else {
        reasonSource = .allPlantRecognized
    }
    let status: PhotoVeganStatus
    if !animalIngredients.isEmpty || !animalAdditives.isEmpty {
        status = .notVegan
    } else if !unrecognized.isEmpty || recognizedIngredientCount == 0 {
        status = .review
    } else {
        status = .vegan
    }

    return PhotoIngredientAnalysis(
        status: status,
        reasonSource: reasonSource,
        culprits: culprits,
        unrecognizedSegments: unrecognized,
        traceWarning: traceWarning
    )
}

struct PhotoIngredientSection {
    let ingredientsText: String
    let trailingText: String
    let hasSupportedHeader: Bool
}

private struct PhotoHeaderMatch {
    let start: Int
    let end: Int
    let languages: Set<String>
}

private let photoEndMarkerPattern = #"(?i)(informaci[oó]n nutricional|informa[cç][aã]o nutricional|valeurs? nutritionnelles?|n[aä]hrwerte|valori nutrizionali|nutrition information|nutrition facts|best before|conservar|consumir preferentemente|mindestens haltbar|zu verbrauchen bis|à consommer|a consommer|da consumarsi|validade|peso neto|poids net|net weight|nettogewicht|peso netto|\b\d+\s*(?:kj|kcal)\b)"#
private let nonIngredientTextRegex = try! NSRegularExpression(pattern: photoEndMarkerPattern)

func isNonIngredientText(_ text: String) -> Bool {
    nonIngredientTextRegex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
}

private func extractPhotoIngredientSection(
    _ text: String,
    preferredLanguage: String?
) -> PhotoIngredientSection {
    let headerPattern = #"(?i)(?<!\p{L})(ingredientes|ingredients|ingrédients|ingredienti|zutaten|inhaltsstoffe|composición|composicion|composition|composizione|composição|composicao)(?!\p{L})\s*:?\s*"#
    let markerPattern = photoEndMarkerPattern
    guard let headerRegex = try? NSRegularExpression(pattern: headerPattern),
          let markerRegex = try? NSRegularExpression(pattern: markerPattern) else {
        return PhotoIngredientSection(
            ingredientsText: text,
            trailingText: "",
            hasSupportedHeader: false
        )
    }

    let fullRange = NSRange(text.startIndex..., in: text)
    let headers = headerRegex.matches(in: text, range: fullRange).compactMap { match -> PhotoHeaderMatch? in
        guard let headerRange = Range(match.range(at: 1), in: text) else { return nil }
        let header = String(text[headerRange]).lowercased()
        let languages: Set<String>
        switch header {
        case "ingredientes": languages = ["es", "pt"]
        case "ingredients": languages = ["en", "fr"]
        case "ingrédients": languages = ["fr"]
        case "ingredienti": languages = ["it"]
        case "zutaten", "inhaltsstoffe": languages = ["de"]
        case "composición", "composicion": languages = ["es"]
        case "composition": languages = ["en", "fr"]
        case "composizione": languages = ["it"]
        case "composição", "composicao": languages = ["pt"]
        default: languages = []
        }
        return PhotoHeaderMatch(
            start: match.range.location,
            end: match.range.location + match.range.length,
            languages: languages
        )
    }
    let firstMarkerStart = markerRegex.firstMatch(in: text, range: fullRange)?.range.location ?? text.utf16.count
    guard !headers.isEmpty else {
        let ingredientsEnd = String.Index(utf16Offset: firstMarkerStart, in: text)
        return PhotoIngredientSection(
            ingredientsText: String(text[..<ingredientsEnd]),
            trailingText: String(text[ingredientsEnd...]),
            hasSupportedHeader: false
        )
    }

    let language = (preferredLanguage ?? "").lowercased()
        .split(separator: "-", omittingEmptySubsequences: true).first
        .map(String.init) ?? ""
    let selected = headers.first { $0.languages.contains(language) } ?? headers[0]
    let nextHeaderStart = headers.first { $0.start > selected.start }?.start ?? text.utf16.count
    let afterHeader = NSRange(location: selected.end, length: text.utf16.count - selected.end)
    let markerAfterHeader = markerRegex.firstMatch(in: text, range: afterHeader)?.range.location ?? text.utf16.count
    let end = min(nextHeaderStart, markerAfterHeader)
    let ingredientsStart = String.Index(utf16Offset: selected.end, in: text)
    let ingredientsEnd = String.Index(utf16Offset: end, in: text)
    let trailingStart = ingredientsEnd
    return PhotoIngredientSection(
        ingredientsText: String(text[ingredientsStart..<ingredientsEnd]),
        trailingText: String(text[trailingStart...]),
        hasSupportedHeader: true
    )
}

private let photoPlantSourceLexemes: Set<String> = Set(lexicon("plantNeutralLexemes"))

private let photoFunctionDescriptorLexemes: Set<String> = Set(lexicon("functionDescriptorLexemes"))

private let photoPlantContainmentLexemes: Set<String> = Set(lexicon("plantNeutralContainsLexemes"))

private let photoPlantPrefixLexemes: Set<String> = Set(lexicon("plantNeutralPrefixLexemes"))

func cleanPhotoIngredientLabel(_ rawSegment: String) -> String? {
    guard let cleaned = cleanFoodFactsLabel(rawSegment) else { return nil }
    let withoutQuantities = cleaned
        .replacingOccurrences(
            of: #"\b\d+(?:[.,]\d+)?\s*%?\b"#,
            with: " ",
            options: .regularExpression
        )
        .replacingOccurrences(of: "%", with: " ")
        .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return withoutQuantities.isEmpty ? nil : cleanFoodFactsLabel(withoutQuantities)
}

func isRecognizedPhotoPlantOrNeutral(
    _ label: String,
    hasKnownNonAnimalAdditive: Bool = false
) -> Bool {
    let normalized = normalizeIngredientSegment(label)
    let hasPlantSource = photoPlantSourceLexemes.contains { lexeme in
        matchesAnimalLexeme(
            lexeme,
            mode: photoPlantLexemeMode(lexeme),
            normalized: normalized
        )
    }
    let hasFunctionDescriptor = photoFunctionDescriptorLexemes.contains { lexeme in
        matchesAnimalLexeme(
            lexeme,
            mode: .tokenExact,
            normalized: normalized
        )
    }
    return hasPlantSource || (hasFunctionDescriptor && hasKnownNonAnimalAdditive)
}

private func isPhotoFunctionDescriptorOnly(_ label: String) -> Bool {
    let normalized = normalizeIngredientSegment(label)
    let hasPlantSource = photoPlantSourceLexemes.contains { lexeme in
        matchesAnimalLexeme(
            lexeme,
            mode: photoPlantLexemeMode(lexeme),
            normalized: normalized
        )
    }
    let hasFunctionDescriptor = photoFunctionDescriptorLexemes.contains { lexeme in
        matchesAnimalLexeme(
            lexeme,
            mode: .tokenExact,
            normalized: normalized
        )
    }
    return hasFunctionDescriptor && !hasPlantSource
}

private func photoPlantLexemeMode(_ lexeme: String) -> AnimalLexemeMatchMode {
    if photoPlantContainmentLexemes.contains(lexeme) {
        return .tokenContains
    }
    if photoPlantPrefixLexemes.contains(lexeme) {
        return .tokenPrefix
    }
    return .tokenExact
}


private func findPhotoAdditiveCodes(in text: String) -> [String] {
    let regex = additiveCodeInTextRegex
    let range = NSRange(text.startIndex..., in: text)
    var codes: [String] = []
    for match in regex.matches(in: text, range: range) {
        guard let matchRange = Range(match.range, in: text) else { continue }
        let raw = String(text[matchRange])
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
        appendUnique(canonicalPhotoAdditiveCode(raw), to: &codes)
    }
    return codes
}

private func canonicalPhotoAdditiveCode(_ rawCode: String) -> String {
    let normalized = normalizeAdditiveCode(rawCode)
    guard normalized.range(of: #"^E\d{3,4}[IVX]+$"#, options: .regularExpression) != nil else {
        return normalized
    }
    return normalized.replacingOccurrences(
        of: #"[IVX]+$"#,
        with: "",
        options: .regularExpression
    )
}

private func appendUnique(_ value: String, to values: inout [String]) {
    if !values.contains(value) {
        values.append(value)
    }
}
