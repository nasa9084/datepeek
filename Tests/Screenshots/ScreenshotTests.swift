import XCTest

/// Takes the App Store screenshots on a simulator, driving Control Center and the Home Screen themselves.
///
/// Attachments named 01 to 03 are the screenshots. The ones from 90 are only there to see what happened
/// when a step fails. The buttons of the system are found by their Japanese or English label.
final class ScreenshotTests: XCTestCase {
    private static let controlIdentifier = "tech.web-apps.datepeek.date"

    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
    }

    /// The date twice, as text and as a symbol, next to one of the system's controls.
    func testControlCenter() {
        // The control is in the gallery only after the app has been opened once
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)

        openControlCenter()
        tapAddControl()
        look("90-editing")
        removeAllControls()

        addControl(Self.controlIdentifier)
        look("90-first-control")
        widenFirstControl()
        look("91-widened")
        addControl(Self.controlIdentifier)
        // Most of the system's other controls are missing or drawn blank on the simulator
        addControl("com.apple.BarcodeScanner.button")
        look("92-all-controls")

        // A tap on the empty part of the grid ends editing
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).tap()
        sleep(3)
        look("01-control-center")
    }

    /// The widget alone on a new page of the Home Screen.
    func testHomeScreen() {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.press(.home)
        sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        sleep(2)
        // While editing, there is an empty page after the last one
        for _ in 0..<2 {
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.6)))
            sleep(2)
        }
        look("93-empty-page")
        tap(button: ["編集", "Edit"])
        sleep(2)
        tap(button: ["ウィジェットを追加", "Add Widget"])
        let field = springboard.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Datepeek")
        let cell = springboard.cells["Datepeek"].firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 10))
        cell.tap()
        sleep(3)
        look("94-widget-gallery")
        // The label starts with the picture of a plus sign
        let add = springboard.buttons.matching(
            NSPredicate(format: "label ENDSWITH %@ OR label ENDSWITH %@", "ウィジェットを追加", "Add Widget")
        ).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        sleep(3)
        tap(button: ["完了", "Done"])
        sleep(3)
        look("02-home-screen")
    }

    func testTheApp() {
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        sleep(3)
        look("03-app")
    }

    private func openControlCenter() {
        let from = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.005))
        let to = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.6))
        from.press(forDuration: 0.05, thenDragTo: to)
        sleep(3)
    }

    /// Clears what an earlier, failed attempt left behind.
    private func removeAllControls() {
        let delete = springboard.buttons["DeleteButton"].firstMatch
        for _ in 0..<12 where delete.exists {
            delete.tap()
            sleep(1)
        }
    }

    private func addControl(_ identifier: String) {
        let control = springboard.buttons[identifier].firstMatch
        // A tap that misses the button ends editing; the next one starts it again, and the one after opens the gallery
        for _ in 0..<5 where !control.exists {
            tapAddControl()
            _ = control.waitForExistence(timeout: 5)
        }
        if !control.exists {
            look("99-control-not-found")
            XCTFail("\(identifier) is not in the gallery")
        }
        // The gallery draws the controls some seconds after it opens
        sleep(3)
        control.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(3)
    }

    /// Taps the plus sign at the top left, which starts editing, or the button at the bottom while editing,
    /// which opens the gallery. Both have the same label.
    private func tapAddControl() {
        tap(button: ["コントロールを追加", "Add a Control", "Add Control", "Add Controls"])
        sleep(2)
    }

    /// Drags the handle at the bottom right of the first control one column to the right.
    private func widenFirstControl() {
        let delete = springboard.buttons["DeleteButton"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        // The remove button sits on the top left corner of the control, which is 74 points wide
        // where the columns are about 86 points apart, on a screen 402 points wide
        let scale = springboard.frame.width / 402
        let corner = springboard.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: delete.frame.midX, dy: delete.frame.midY))
        let handle = corner.withOffset(CGVector(dx: 55 * scale, dy: 57 * scale))
        handle.press(
            forDuration: 0.1,
            thenDragTo: handle.withOffset(CGVector(dx: 95 * scale, dy: 0)),
            withVelocity: .slow,
            thenHoldForDuration: 0.5
        )
        sleep(2)
    }

    private func tap(button labels: [String]) {
        let button = springboard.buttons.matching(NSPredicate(format: "label IN %@", labels)).firstMatch
        if !button.waitForExistence(timeout: 5) {
            look("99-button-not-found")
            XCTFail("No button labelled \(labels)")
        }
        button.tap()
    }

    private func look(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
        guard name.hasPrefix("9") else { return }
        let tree = XCTAttachment(string: springboard.debugDescription)
        tree.name = name + "-tree"
        tree.lifetime = .keepAlways
        add(tree)
    }
}
