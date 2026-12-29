import XCTest
@testable import VeganLens

final class VeganAnalyzerTests: XCTestCase {
    func testUnknownWithoutIngredientsReportsNoIngredientData() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: " \n "
        )

        XCTAssertTrue(isStatus(analysis.status, .unknown))
        XCTAssertFalse(analysis.hasIngredientData)
    }

    func testIngredientTextAloneReportsIngredientData() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Harina de trigo, azúcar"
        )

        XCTAssertTrue(analysis.hasIngredientData)
        XCTAssertTrue(isStatus(analysis.status, .vegan))
    }

    func testDecisiveVeganTagReturnsVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: nil
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .decisiveTag)
    }

    func testDecisiveNonVeganTagReturnsNotVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:non-vegan"],
            ingredients: nil
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .decisiveTag)
    }

    func testDecisiveMaybeTagReturnsMaybe() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:maybe-vegan"],
            ingredients: nil
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .decisiveTag)
    }

    func testIngredientNoReturnsNotVeganAndCollectsNames() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil),
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil),
            ]
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Gelatin"])
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .structuredNonVeganIngredient)
    }

    func testIngredientMaybeReturnsMaybeAndCollectsNames() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:mono and diglycerides", vegan: "maybe", vegetarian: nil)
            ]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertEqual(analysis.doubtfulIngredients, ["Mono And Diglycerides"])
        XCTAssertEqual(analysis.reason?.source, .structuredDoubtfulIngredient)
    }

    func testIngredientYesReturnsVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:water", vegan: "yes", vegetarian: nil)
            ]
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .structuredVeganIngredient)
    }

    func testUnknownWhenInputsAreEmptyOrNil() {
        let nilAnalysis = analyzeVegan(ingredientsAnalysisTags: nil, ingredients: nil)
        let emptyAnalysis = analyzeVegan(ingredientsAnalysisTags: [], ingredients: [])

        XCTAssertTrue(isStatus(nilAnalysis.status, .unknown))
        XCTAssertTrue(isStatus(emptyAnalysis.status, .unknown))
        XCTAssertTrue(nilAnalysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(nilAnalysis.doubtfulIngredients.isEmpty)
    }

    func testAnimalAdditiveReturnsNotVeganAndReportsCode() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            additivesTags: ["en:e441"]
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["E441"])
        XCTAssertEqual(analysis.reason?.source, .additiveAnimal)
        XCTAssertEqual(analysis.reason?.evidence, ["E441"])
    }

    func testAnimalAdditiveCodeInIngredientTextReturnsNotVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Ingredients: E120, water"
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["E120"])
        XCTAssertEqual(analysis.reason?.source, .additiveAnimal)
    }

    func testAnimalAdditiveRomanSubindexInIngredientTextReturnsNotVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Ingredients: E120II"
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["E120"])
        XCTAssertEqual(analysis.reason?.source, .additiveAnimal)
    }

    func testUncertainAdditiveReturnsMaybeWithoutCallingItNotVegan() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            additivesTags: ["en:e270"]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertEqual(analysis.doubtfulIngredients, ["E270"])
        XCTAssertEqual(analysis.reason?.source, .additiveUncertain)
    }

    func testUncertainAdditiveDoesNotDegradeExistingNonVeganIngredient() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil)
            ],
            additivesTags: ["en:e270"]
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Gelatin"])
        XCTAssertEqual(analysis.reason?.source, .structuredNonVeganIngredient)
    }

    func testExplicitlyDoubtfulIngredientTakesPriorityOverGeneralVeganTag() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: [OffIngredient(text: "en:mono and diglycerides", vegan: "maybe", vegetarian: nil)]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertEqual(analysis.reason?.source, .structuredDoubtfulIngredient)
        XCTAssertFalse(analysis.doubtfulIngredients.isEmpty)
    }

    func testDecisiveVeganTagWinsOverUncertainAdditive() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: nil,
            additivesTags: ["en:e471"]
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .decisiveTag)
    }

    func testAnimalAdditiveOverridesDecisiveVeganTag() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: nil,
            additivesTags: ["en:e120"]
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["E120"])
        XCTAssertEqual(analysis.reason?.source, .additiveAnimal)
    }

    func testVegetalProductRemainsVeganWithPlantAdditive() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:water", vegan: "yes", vegetarian: nil)
            ],
            additivesTags: ["en:e140"]
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
    }

    func testCleanFoodFactsLabelStripsPrefixAndNormalizesCasing() {
        XCTAssertEqual(cleanFoodFactsLabel("en:tree_nuts"), "Treenuts")
        XCTAssertEqual(cleanFoodFactsLabel("en:carmine"), "Carmine")
        XCTAssertEqual(cleanFoodFactsLabel("en:GLUTEN_free"), "Glutenfree")
    }

    func testCleanFoodFactsLabelReturnsNilForBlankValues() {
        XCTAssertNil(cleanFoodFactsLabel(nil))
        XCTAssertNil(cleanFoodFactsLabel(""))
        XCTAssertNil(cleanFoodFactsLabel("   "))
    }

    func testCleanFoodFactsLabelStripsMarkupBeforeDecodingEntities() {
        XCTAssertEqual(
            cleanFoodFactsLabel("<b>fr:lait crème</b> &amp; sucre"),
            "Lait Crème & Sucre"
        )
        XCTAssertEqual(
            cleanFoodFactsLabel("&lt;b&gt;lait&lt;/b&gt;"),
            "<b>lait</b>"
        )
    }

    func testUnknownIngredientTextUsesHeuristic() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Vollmilchpulver, Zucker"
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Vollmilchpulver"])
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertTrue(analysis.heuristic)
    }

    func testHeuristicDetectsAnimalIngredientInsideMarkup() {
        XCTAssertEqual(detectAnimalIngredients("<b>lait</b>, sucre").count, 1)
    }

    func testPlantOnlyIngredientTextBecomesVeganHeuristic() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Zutaten: Weizenmehl, Zucker, Salz"
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.heuristic)
        XCTAssertEqual(analysis.reason?.source, .textPlantIngredients)

        let unknown = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Zutaten: Weizenmehl, Mischung"
        )
        XCTAssertTrue(isStatus(unknown.status, .maybe))
        XCTAssertEqual(unknown.reason?.source, .unconfirmedIngredients)
        XCTAssertEqual(unknown.reason?.evidence, ["Mischung"])
    }

    func testDairyNamedFlavoursAreReportedAsDoubtful() {
        let doubtful = [
            "aroma a mantequilla",
            "aroma natural de mantequilla",
            "butter flavouring",
            "arôme beurre",
            "Butteraroma",
            "aroma de queso"
        ]

        for text in doubtful {
            let analysis = analyzeVegan(
                ingredientsAnalysisTags: nil,
                ingredients: nil,
                ingredientsText: text
            )

            XCTAssertTrue(isStatus(analysis.status, .maybe))
            XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
            XCTAssertEqual(analysis.doubtfulIngredients, [cleanFoodFactsLabel(text)!])
            XCTAssertEqual(analysis.reason?.source, .flavourDairyName)
        }
    }

    func testAnimalSignalsRemainNotVeganAndPlantQualifiersRemainVegan() {
        for text in [
            "aroma de mantequilla (lactosuero)",
            "aroma de mantequilla y gelatina",
            "mantequilla",
            "leche entera"
        ] {
            let analysis = analyzeVegan(
                ingredientsAnalysisTags: nil,
                ingredients: nil,
                ingredientsText: text
            )

            XCTAssertTrue(isStatus(analysis.status, .notVegan))
        }
        XCTAssertEqual(
            analyzeVegan(
                ingredientsAnalysisTags: nil,
                ingredients: nil,
                ingredientsText: "aroma de mantequilla (lactosuero)"
            ).doubtfulIngredients,
            ["Aroma De Mantequilla"]
        )

        let plantQualified = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "mantequilla de cacahuete", vegan: "yes", vegetarian: nil)
            ]
        )
        XCTAssertTrue(isStatus(plantQualified.status, .vegan))
        XCTAssertTrue(plantQualified.nonVeganIngredients.isEmpty)
    }

    func testStructuredDairyNamedFlavourIsReclassifiedAsDoubtful() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "aroma de mantequilla", vegan: "no", vegetarian: nil)
            ]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertEqual(analysis.doubtfulIngredients, ["Aroma De Mantequilla"])
        XCTAssertEqual(analysis.reason?.source, .flavourDairyName)
    }

    func testRealIngredientsAreCheckedEvenWithDecisiveVeganTag() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: nil,
            ingredientsText: "Vollmilchpulver, Zucker"
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Vollmilchpulver"])
        XCTAssertTrue(analysis.heuristic)
    }

    func testVeganSealResolvesUnknownAndProvidesReason() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            labelsTags: ["en:certified-vegan"]
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertEqual(analysis.reason?.source, .veganSeal)
    }

    func testMeatAlternativeCategoryIsNotVeganEvidence() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            categoriesTags: ["en:plant-based-meat-substitutes"]
        )

        XCTAssertTrue(isStatus(analysis.status, .unknown))
        XCTAssertNil(analysis.reason)
    }

    func testParentheticalTraceWarningDoesNotHideLaterMilk() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Flour (may contain egg), milk."
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Milk"])
    }

    func testSpacedAdditiveCodeIsDetected() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Sugar, colour E 120."
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.reason?.source, .additiveAnimal)
    }

    func testVeganSealReportsStructuredConflictAsMaybe() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil)
            ],
            labelsTags: ["en:certified-vegan"]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertEqual(analysis.doubtfulIngredients, ["Gelatin"])
        XCTAssertEqual(analysis.reason?.source, .sealConflict)
    }

    func testVeganSealAndNonVeganTagConflictWithoutInventingIngredient() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:non-vegan"],
            ingredients: [
                OffIngredient(text: "Harina de trigo", vegan: "yes", vegetarian: nil)
            ],
            ingredientsText: "Harina de trigo, azúcar",
            labelsTags: ["en:certified-vegan"]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertEqual(analysis.reason?.source, .sealConflict)
        XCTAssertEqual(analysis.reason?.evidence, ["en:non-vegan"])
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
    }

    func testUnverifiedNonVeganTagDowngradesToMaybe() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:non-vegan"],
            ingredients: [
                OffIngredient(text: "Harina de trigo", vegan: "yes", vegetarian: nil)
            ],
            ingredientsText: "Harina de trigo, azúcar, aceite de girasol."
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .unverifiedNonVeganTag)
        XCTAssertTrue(analysis.reason?.evidence.isEmpty == true)
    }

    func testVeganClassificationKeepsRelevantTraceExplanation() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:vegan"],
            ingredients: [OffIngredient(text: "en:milk", vegan: "no", vegetarian: nil)],
            ingredientsText: "Harina de trigo, azúcar. Puede contener trazas de leche."
        )
        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertEqual(analysis.reason?.source, .tracesOnly)
        XCTAssertEqual(analysis.reason?.evidence, ["Milk"])
    }

    func testTaxonomizedMilkTraceIsFiltered() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: ["en:non-vegan"],
            ingredients: [
                OffIngredient(text: "en:milk", vegan: "no", vegetarian: nil)
            ],
            ingredientsText: "Harina de trigo, azúcar. Puede contener trazas de leche."
        )

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertTrue(analysis.nonVeganIngredients.isEmpty)
        XCTAssertTrue(analysis.doubtfulIngredients.isEmpty)
        XCTAssertEqual(analysis.reason?.source, .tracesOnly)
        XCTAssertEqual(analysis.reason?.evidence, ["Milk"])
    }

    func testNestedAnimalSubIngredientIsNamed() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(
                    text: "Cobertura de chocolate",
                    vegan: nil,
                    vegetarian: nil,
                    ingredients: [
                        OffIngredient(text: "Leche en polvo", vegan: "no", vegetarian: nil)
                    ]
                )
            ],
            ingredientsText: "Cobertura de chocolate (azúcar, leche en polvo)"
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.nonVeganIngredients, ["Leche En Polvo"])
    }

    func testRealGelatinConflictsWithVeganSeal() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil)
            ],
            labelsTags: ["en:vegan"]
        )

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertEqual(analysis.doubtfulIngredients, ["Gelatin"])
        XCTAssertEqual(analysis.reason?.source, .sealConflict)
    }

    func testMeatAlternativeCategoryDoesNotOverrideStructuredNonVeganIngredient() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: [
                OffIngredient(text: "en:gelatin", vegan: "no", vegetarian: nil)
            ],
            categoriesTags: ["en:meat-substitutes"]
        )

        XCTAssertTrue(isStatus(analysis.status, .notVegan))
        XCTAssertEqual(analysis.reason?.source, .structuredNonVeganIngredient)
    }

    func testHeuristicReasonIsMarkedAsTextBased() {
        let analysis = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: nil,
            ingredientsText: "Vollmilchpulver, Zucker"
        )

        XCTAssertEqual(analysis.reason?.source, .heuristicText)
        XCTAssertEqual(analysis.reason?.evidence, ["Vollmilchpulver"])
    }

    func testTextOnlyPlantIngredientsAreVeganAndUnknownOnesAreNamed() {
        let plant = analyzeVegan(ingredientsAnalysisTags: nil, ingredients: nil, ingredientsText: "Zutaten: Weizenmehl, Zucker, Salz")
        XCTAssertTrue(isStatus(plant.status, .vegan))
        XCTAssertEqual(plant.reason?.source, .textPlantIngredients)
        XCTAssertTrue(plant.heuristic)
        let unknown = analyzeVegan(ingredientsAnalysisTags: nil, ingredients: nil, ingredientsText: "Zutaten: Weizenmehl, Mischung")
        XCTAssertEqual(unknown.reason, VeganReason(source: .unconfirmedIngredients, evidence: ["Mischung"]))
    }

    func testUnconfirmedIngredientsAreNamedInTheReason() {
        let water = OffIngredient(text: "water", vegan: "yes", vegetarian: nil)
        let analysis = analyzeVegan(ingredientsAnalysisTags: nil, ingredients: [water], ingredientsText: "water, mixture")

        XCTAssertTrue(isStatus(analysis.status, .maybe))
        XCTAssertEqual(analysis.reason, VeganReason(source: .unconfirmedIngredients, evidence: ["Mixture"]))
    }

    func testPlantBasedTextPartsAndParentsWithClassifiedChildrenConfirmVegan() {
        let structured = [
            OffIngredient(text: "harina de trigo", vegan: "yes", vegetarian: nil),
            OffIngredient(
                text: "emulgente",
                vegan: nil,
                vegetarian: nil,
                ingredients: [OffIngredient(text: "lecitina de soja", vegan: "yes", vegetarian: nil)]
            )
        ]
        let text = "Galleta: Ingredientes: harina de trigo, canela, emulgente (lecitina de soja). " +
            "Información nutricional: grasas: 29g. Mixture"
        let analysis = analyzeVegan(ingredientsAnalysisTags: nil, ingredients: structured, ingredientsText: text)

        XCTAssertTrue(isStatus(analysis.status, .vegan))
        XCTAssertEqual(ingredientTextLabels(["Pan: Ingredientes: harina", " 20%", " sal"]), ["Harina", "Sal"])
        let withUnknown = analyzeVegan(
            ingredientsAnalysisTags: nil,
            ingredients: structured,
            ingredientsText: "harina de trigo, compuesto, emulgente (lecitina de soja)"
        )
        XCTAssertEqual(withUnknown.reason, VeganReason(source: .unconfirmedIngredients, evidence: ["Compuesto"]))
    }
}

private func isStatus(_ lhs: VeganStatus, _ rhs: VeganStatus) -> Bool {
    switch (lhs, rhs) {
    case (.vegan, .vegan), (.notVegan, .notVegan), (.maybe, .maybe), (.unknown, .unknown):
        return true
    default:
        return false
    }
}
