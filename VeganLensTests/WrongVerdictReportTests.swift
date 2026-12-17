import XCTest
@testable import VeganLens

final class WrongVerdictReportTests: XCTestCase {
    func testReportIncludesProductVerdictReasonAndTruncatedIngredients() {
        let ingredients = String(repeating: "harina de trigo, ", count: 200) + "FINAL"
        let report = wrongVerdictReportText(
            productName: "Polvorones",
            barcode: "8410637119044",
            verdict: "Dudoso",
            reason: "No se confirma el origen de: Aroma",
            ingredients: ingredients,
            appVersion: "9.9.9"
        )

        for expected in ["Polvorones", "8410637119044", "Dudoso", "No se confirma el origen de: Aroma", "harina de trigo", "9.9.9"] {
            XCTAssertTrue(report.contains(expected), "missing \(expected)")
        }
        XCTAssertFalse(report.contains("FINAL"))
    }

    func testMailURLIsAddressedToTheReportInboxAndEncodesTheReport() throws {
        let url = try XCTUnwrap(wrongVerdictMailURL(subject: "Veredicto incorrecto", body: "Sal & azúcar + agua\nFin"))
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))

        XCTAssertEqual(components.scheme, "mailto")
        XCTAssertEqual(components.path, "r.alvarezmar@gmail.com")
        XCTAssertEqual(components.queryItems?.first { $0.name == "subject" }?.value, "Veredicto incorrecto")
        XCTAssertEqual(components.queryItems?.first { $0.name == "body" }?.value, "Sal & azúcar + agua\nFin")
    }
}
