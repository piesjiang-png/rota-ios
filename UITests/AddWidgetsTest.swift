//
//  AddWidgetsTest.swift
//  Rota — screenshot automation helper.
//
//  Automates Springboard to place Rota's widgets on the simulator home
//  screen for App Store screenshots. Run on a booted simulator with the
//  app (and its demo data) already installed.
//

import XCTest

final class AddWidgetsTest: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAddLargeWidget() throws {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.activate()
        sleep(1)

        // Enter jiggle mode with a long-press on an empty spot.
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62))
            .press(forDuration: 2.0)
        sleep(1)

        // iOS 18+: "Edit" (top-left) → "Add Widget".
        let edit = springboard.buttons["Edit"]
        if edit.waitForExistence(timeout: 4) {
            edit.tap()
            let addWidget = springboard.buttons["Add Widget"]
            if addWidget.waitForExistence(timeout: 4) {
                addWidget.tap()
            } else {
                dumpTree(springboard, tag: "no-add-widget-menu")
            }
        } else {
            // Older flow: "+" button.
            let plus = springboard.buttons["Add Widget"].exists
                ? springboard.buttons["Add Widget"]
                : springboard.buttons["add-widget-button"]
            if plus.waitForExistence(timeout: 3) {
                plus.tap()
            } else {
                dumpTree(springboard, tag: "no-edit-button")
                XCTFail("Could not enter widget gallery")
            }
        }

        // Search for Rota in the gallery.
        let search = springboard.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 6), "gallery search missing")
        search.tap()
        search.typeText("Rota")
        sleep(2)

        // Open the Rota widget page from the results.
        let rotaResult = springboard.cells
            .containing(NSPredicate(format: "label CONTAINS[c] 'Rota'")).firstMatch
        if rotaResult.waitForExistence(timeout: 4) {
            rotaResult.tap()
        } else {
            let alt = springboard.staticTexts["Rota"].firstMatch
            if alt.waitForExistence(timeout: 3) {
                alt.tap()
            } else {
                dumpTree(springboard, tag: "no-rota-result")
                XCTFail("Rota not found in gallery")
            }
        }
        sleep(2)

        // The size pager starts on Small: swipe twice for Large.
        springboard.swipeLeft()
        sleep(1)
        springboard.swipeLeft()
        sleep(1)

        let confirm = springboard.buttons[" Add Widget"].exists
            ? springboard.buttons[" Add Widget"]
            : springboard.buttons["Add Widget"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 4), "Add Widget confirm missing")
        confirm.tap()
        sleep(2)

        // Leave jiggle mode.
        let done = springboard.buttons["Done"]
        if done.waitForExistence(timeout: 3) {
            done.tap()
        } else {
            XCUIDevice.shared.press(.home)
        }
        sleep(2)
    }

    private func dumpTree(_ app: XCUIApplication, tag: String) {
        let description = app.debugDescription
        let url = URL(fileURLWithPath: "/tmp/springboard_\(tag).txt")
        try? description.write(to: url, atomically: true, encoding: .utf8)
        print("=== TREE \(tag) ===")
        print(description.prefix(4000))
    }
}
