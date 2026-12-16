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

private let photoPlantSourceLexemes: Set<String> = [
    "agua", "water", "wasser", "eau", "acqua",
    "sal", "salt", "salz", "sel", "sale",
    "azucar", "sugar", "zucker", "sucre", "zucchero", "acucar",
    "harina", "flour", "mehl", "weizenmehl", "farine", "farina",
    "trigo", "wheat", "weizen", "ble", "grano", "frumento",
    "arroz", "rice", "reis", "riz", "riso",
    "maiz", "corn", "mais",
    "avena", "oat", "oats", "hafer", "avoine", "aveia",
    "centeno", "rye", "roggen", "seigle", "segale", "centeio",
    "cebada", "barley", "gerste", "orge", "orzo", "cevada",
    "almidon", "starch", "starke", "amidon", "amido",
    "aceite", "oil", "oleo", "ol", "oel", "huile", "olio",
    "girasol", "sunflower", "sonnenblume", "tournesol", "girasole", "girassol",
    "oliva", "olive", "aceituna", "azeitona", "granada", "pomegranate", "granatapfel",
    "melograno", "grenade", "zumo", "juice", "saft", "jus", "succo", "suco",
    "canola", "colza", "rapeseed", "raps",
    "coco", "coconut", "kokos", "cocco",
    "soja", "soy", "soya",
    "cacahuete", "peanut", "erdnuss", "arachide", "amendoim",
    "almendra", "almond", "mandel", "amande", "mandorla",
    "anacardo", "cashew", "anacard", "noix de cajou",
    "avellana", "hazelnut", "haselnuss", "noisette", "nocciola",
    "nuez", "walnut", "walnuss", "noix", "noce",
    "pistacho", "pistachio", "pistazie", "pistache", "pistacchio",
    "cacao", "cocoa", "kakao",
    "chocolate", "chocolat", "cioccolato",
    "levadura", "yeast", "hefe", "levure", "lievito", "fermento",
    "vinagre", "vinegar", "essig", "vinaigre", "aceto",
    "tomate", "tomato", "tomaten", "pomodoro",
    "patata", "potato", "kartoffel", "pomme de terre", "patate",
    "cebolla", "onion", "zwiebel", "oignon", "cipolla", "cebola",
    "ajo", "garlic", "knoblauch", "ail", "aglio", "alho",
    "zanahoria", "carrot", "karotte", "carotte", "carota", "cenoura",
    "pimiento", "bell pepper", "paprika", "poivron", "peperone", "pimento",
    "guisante", "pea", "erbse", "pois", "pisello", "ervilha",
    "lenteja", "lentil", "linse", "lentille", "lenticchia", "lentilha",
    "garbanzo", "chickpea", "kichererbse", "pois chiche", "cece", "grao",
    "frijol", "bean", "bohne", "haricot", "fagiolo", "feijao",
    "manteca de cacao", "cocoa butter", "kakaobutter", "beurre de cacao",
    "burro di cacao", "manteiga de cacau",
    "malta", "malt", "malz", "malto", "malte",
    "semola", "semolina", "griess", "semoule",
    "salvado", "bran", "kleie", "son", "crusca", "farelo",
    "dextrosa", "dextrose", "dextrosio",
    "glucosa", "glucose", "glukose", "glucosio", "glicose",
    "jarabe", "syrup", "sirup", "sirop", "sciroppo", "xarope",
    "sirope", "fibra", "fiber", "faser", "fibre",
    "maltodextrina", "maltodextrin", "maltodextrine", "maltodestrina",
    "bicarbonato", "bicarbonate", "natriumbicarbonat",
    "carbonato", "carbonate", "karbonat",
    "acido citrico", "citric acid", "zitronensaure", "acide citrique",
    "acido ascorbico", "ascorbic acid", "ascorbinsaure", "acide ascorbique",
    "citrato", "citrate", "citrat",
    "celulosa", "cellulose", "zellulose",
    "pectina", "pectin", "pektin", "pectine",
    "goma guar", "guar gum", "guarkernmehl", "gomme guar", "gomma di guar",
    "dioxido de silicio", "silicon dioxide", "siliciumdioxid",
    "dioxyde de silicium", "diossido di silicio",
    "proteina de guisante", "pea protein", "erbsenprotein",
    "proteine de pois", "proteina di pisello", "proteina de ervilha",
    "proteina de soja", "soy protein", "sojaprotein",
    "proteine de soja", "proteina di soia",
    "agar", "tapioca", "quinoa",
    "mijo", "millet", "hirse", "miglio", "milheto",
    "espelta", "spelt", "dinkel", "epeautre", "farro",
    "sesamo", "sesame", "sesam", "gergelim",
    "lino", "flax", "lein", "lin", "linho",
    "chia",
    "xantana", "xanthan gum", "xanthangummi", "gomme xanthane",
    "gomma xantana", "goma xantana",
    "garrofin", "locust bean gum", "johannisbrotkernmehl",
    "gomme de caroube", "gomma di carruba", "goma de alfarroba",
    "vainilla", "vanilla", "vanille", "vaniglia", "baunilha",
    "oregano", "basil", "basilikum", "basilic", "basilico", "manjericao",
    "pimienta", "pepper", "pfeffer", "poivre", "pepe", "pimenta",
    "extracto de vainilla", "vanilla extract", "vanilleextrakt",
    "extrait de vanille", "estratto di vaniglia", "extrato de baunilha",
    "vainillina", "vanillin", "vanilline", "vanillina", "vanilina",
    "canela", "cinnamon", "zimt", "cannelle", "cannella",
    "naranja", "orange", "orangen", "arancia", "laranja",
    "limon", "lemon", "zitrone", "citron", "limone", "limao",
    "palma", "palm", "palme", "palmiste", "palmkern", "palmisto",
    "grasa vegetal", "vegetable fat", "pflanzenfett", "graisse vegetale", "grasso vegetale", "gordura vegetal",
    "almendras", "almonds", "mandeln", "amandes", "mandorle", "amendoa", "amendoas",
    "nueces", "walnuts", "walnusse", "nozes",
    "avellanas", "hazelnuts", "haselnusse", "noisettes", "nocciole", "avelas",
    "fructosa", "fructose", "fruktose", "fruttosio", "frutose"
]

private let photoFunctionDescriptorLexemes: Set<String> = [
    "colorante", "colour", "color", "farbstoff", "colorant",
    "acidulante", "acidity", "acido", "acid", "saure", "acide",
    "regulador", "regulator", "regulateur", "regolatore",
    "conservante", "preservative", "konservierung", "conservateur",
    "antioxidante", "antioxidant", "antioxidans", "antioxydant", "antiossidante",
    "emulgente", "emulsifier", "emulgator", "emulsifiant", "emulsionante",
    "espesante", "thickener", "verdickungsmittel", "epaississant", "addensante",
    "extracto", "extract", "extrakt", "extrait", "estratto",
    "lecitina", "lecithin", "lecithine",
    "fruta", "fruit", "obst", "fruits", "frutta",
    "vegetal", "vegetable", "gemuse", "legume", "verdura", "hortalica",
    "semilla", "seed", "samen", "graine", "seme",
    "especia", "spice", "gewurz", "epice", "spezia", "especiaria",
    "aroma", "flavor", "arome",
    "backtriebmittel", "gasificante", "agente lievitante", "levedante",
    "poudre a lever", "levure chimique", "raising agent"
]

private let photoPlantContainmentLexemes: Set<String> = [
    "salz", "zucker", "mehl", "sonnenblume"
]

private let photoPlantPrefixLexemes: Set<String> = ["granatapfel"]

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
