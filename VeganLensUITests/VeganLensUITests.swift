import XCTest

final class VeganLensUITests: XCTestCase {
    func testAppLaunchesAndShowsScannerScreen() {
        let app = launchApp()

        XCTAssertTrue(app.waitForExistence(timeout: 5))
        XCTAssertTrue(
            app.descendants(matching: .any)["main-scanner-screen"].waitForExistence(timeout: 5)
        )
    }

    func testSettingsShowsPrivacyPolicyRow() {
        let app = launchApp()

        XCTAssertTrue(app.tapTab(3))

        let privacyPolicyRow = app.descendants(matching: .any)["privacy-policy-row"]
        for _ in 0..<3 {
            if privacyPolicyRow.exists && privacyPolicyRow.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(privacyPolicyRow.waitForExistence(timeout: 5) && privacyPolicyRow.isHittable, app.debugDescription)
    }

    func testSettingsGroupsScannerAndAppearanceControls() {
        let app = launchApp()
        XCTAssertTrue(app.tapTab(3))
        let elements = app.descendants(matching: .any)
        let scanner = elements["settings-scanner-row"]
        XCTAssertTrue(scanner.waitForExistence(timeout: 5))
        XCTAssertFalse(elements["result-mode-picker"].exists)
        scanner.tap()
        XCTAssertTrue(elements["result-mode-picker"].waitForExistence(timeout: 5))
        XCTAssertTrue(elements["settings-alternatives-toggle"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        let appearance = elements["settings-appearance-row"]
        for _ in 0..<4 where !(appearance.exists && appearance.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(appearance.waitForExistence(timeout: 5))
        appearance.tap()
        XCTAssertTrue(elements["settings-theme-picker"].waitForExistence(timeout: 5))
        XCTAssertTrue(elements["accessibility-colorblind-toggle"].exists)
    }

    func testMedicineSearchFieldAcceptsTyping() {
        let app = launchApp()

        XCTAssertTrue(app.tapToolbarButton("search-button"))

        let picker = app.segmentedControls["search_mode_picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5), app.debugDescription)
        picker.buttons.element(boundBy: 1).tap()

        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), app.debugDescription)
        field.tap()
        field.typeText("ibuprofeno")

        XCTAssertTrue(waitForValue("ibuprofeno", in: field), "\(String(describing: field.value))")
    }

    func testFoodSearchFieldAcceptsTyping() {
        let app = launchApp()

        XCTAssertTrue(app.tapToolbarButton("search-button"))

        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), app.debugDescription)
        field.tap()
        field.typeText("tofu")

        XCTAssertTrue(waitForValue("tofu", in: field), "\(String(describing: field.value))")
    }

    func testMedicineSearchFieldStaysVisibleWithKeyboardAndLargeText() {
        let app = launchApp(arguments: ["-accessibility_text_size", "extra_large"])

        XCTAssertTrue(app.tapToolbarButton("search-button"))

        let picker = app.segmentedControls["search_mode_picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5), app.debugDescription)
        picker.buttons.element(boundBy: 1).tap()

        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), app.debugDescription)
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)

        let navigationBar = app.navigationBars.firstMatch
        XCTAssertGreaterThanOrEqual(field.frame.minY, navigationBar.frame.maxY - 1, app.debugDescription)
        XCTAssertTrue(field.isHittable, app.debugDescription)
        field.typeText("ibuprofeno")

        XCTAssertTrue(waitForValue("ibuprofeno", in: field), "\(String(describing: field.value))")
    }

    func testChoosingMedicinesFocusesSearchField() {
        let app = launchApp()

        XCTAssertTrue(app.tapToolbarButton("search-button"))

        let picker = app.segmentedControls["search_mode_picker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5), app.debugDescription)
        picker.buttons.element(boundBy: 1).tap()

        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(waitForKeyboardFocus(field), app.debugDescription)
        app.typeText("ibuprofeno")

        XCTAssertTrue(waitForValue("ibuprofeno", in: field), "\(String(describing: field.value))")
    }

    func testTappingSearchFieldPaddingFocusesIt() {
        let app = launchApp()

        XCTAssertTrue(app.tapToolbarButton("search-button"))

        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), app.debugDescription)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: -8)).tap()
        XCTAssertTrue(waitForKeyboardFocus(field), app.debugDescription)
    }

    private func waitForValue(_ value: String, in element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    private func waitForKeyboardFocus(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "hasKeyboardFocus == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    private func launchApp(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += arguments
        installSystemPermissionMonitor()
        app.launch()

        let onboardingDismiss = app.buttons["onboarding-dismiss"]
        if onboardingDismiss.waitForExistence(timeout: 15) {
            onboardingDismiss.tap()
        }

        return app
    }
}
