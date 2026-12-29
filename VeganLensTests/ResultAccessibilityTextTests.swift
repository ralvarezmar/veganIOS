import XCTest
@testable import VeganLens

final class ResultAccessibilityTextTests: XCTestCase {
    func testPositiveReasonsDescribeBasisWithoutRepeatingEvidence() {
        for (source, key) in [(VeganReasonSource.structuredVeganIngredient, "vegan_reason_structured_vegan"),
                              (.decisiveTag, "vegan_reason_decisive_tag"),
                              (.veganSeal, "vegan_reason_vegan_seal"),
                              (.textPlantIngredients, "vegan_reason_text_plant_ingredients")] {
            let reason = VeganReason(source: source, evidence: ["en:vegan", "rice", "salt", "water"])
            XCTAssertTrue(verdictCauses(reason).isEmpty)
            XCTAssertEqual(veganReasonText(reason, showAll: true), L(key))
        }
    }

    func testPreviewCountsOnlyDistinctCausesAndExpandsInOrder() throws {
        for source in [VeganReasonSource.structuredNonVeganIngredient, .structuredDoubtfulIngredient, .tracesOnly] {
            let reason = VeganReason(source: source, evidence: ["en:milk", " milk ", "", "egg", "E120", "honey"])
            XCTAssertEqual(verdictCauses(reason), ["Milk", "egg", "E120", "honey"])
            let preview = try XCTUnwrap(veganReasonText(reason))
            XCTAssertTrue(preview.contains("Milk, egg, E120"))
            XCTAssertTrue(preview.contains(String(format: L("vegan_reason_more"), 1)))
            XCTAssertFalse(preview.contains("honey"))
            let expanded = try XCTUnwrap(veganReasonText(reason, showAll: true))
            XCTAssertTrue(expanded.contains("Milk, egg, E120, honey"))
        }
    }

    func testNamedSealShowsItsDisplayNameWithoutTheTechnicalTag() throws {
        let reason = VeganReason(source: .veganSeal, evidence: ["en:v-label-vegan"])
        let text = try XCTUnwrap(veganReasonText(reason))
        XCTAssertTrue(text.contains("V-Label Vegan"))
        XCTAssertFalse(text.contains("en:"))
    }

    func testSealConflictDistinguishesLabelsFromIngredients() {
        let labels = VeganReason(source: .sealConflict, evidence: ["en:non-vegan"])
        XCTAssertEqual(veganReasonText(labels), L("vegan_reason_conflicting_labels"))
        let ingredients = VeganReason(source: .sealConflict, evidence: ["en:gelatin"])
        XCTAssertEqual(glossaryIngredients(for: verdictCauses(ingredients)), [.gelatin])
        XCTAssertEqual(veganReasonText(ingredients), String(format: L("vegan_reason_seal_conflict"), "Gelatin"))
    }

    func testCombinesVerdictAccessibilityText() {
        XCTAssertEqual(
            verdictAccessibilityText(
                headline: "Vegan",
                subtitle: "No animal ingredients",
                explanation: "Explanation"
            ),
            "Vegan. No animal ingredients. Explanation"
        )
        XCTAssertEqual(
            verdictAccessibilityText(
                headline: "Vegan",
                subtitle: "No animal ingredients",
                explanation: nil
            ),
            "Vegan. No animal ingredients"
        )
    }
}
