import XCTest

/// EXPLORATION: finds out how far Control Center and the widget gallery can be driven on the simulator.
/// Every step leaves a screenshot and the element tree.
final class ScreenshotTests: XCTestCase {
    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = true
    }

    func testAControlCenter() {
        app.launch()
        sleep(3)
        look("10-app")

        XCUIDevice.shared.press(.home)
        sleep(2)
        openControlCenter()
        look("11-cc")

        for label in ["コントロールを追加", "追加", "編集", "Add Controls", "Edit"] {
            let b = springboard.buttons[label].firstMatch
            if b.exists && b.isHittable { b.tap(); break }
        }
        sleep(2)
        look("12-cc-plus")
        // The + at the top left, wherever the tree does not name it
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.09, dy: 0.09)).tap()
        sleep(2)
        look("13-cc-plus-by-place")
        for label in ["コントロールを追加", "Add a Control"] {
            let b = springboard.descendants(matching: .any)[label].firstMatch
            if b.exists { b.tap(); break }
        }
        sleep(3)
        look("14-cc-gallery")
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Datepeek")
            sleep(3)
        }
        look("15-cc-search")
    }

    func testBWidget() {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.press(.home)
        sleep(2)
        look("20-home")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        sleep(2)
        look("21-home-edit")
        for label in ["編集", "Edit"] {
            let b = springboard.buttons[label].firstMatch
            if b.exists { b.tap(); break }
        }
        sleep(2)
        look("22-home-menu")
        for label in ["ウィジェットを追加", "Add Widget"] {
            let b = springboard.buttons[label].firstMatch
            if b.exists { b.tap(); break }
        }
        sleep(4)
        look("23-gallery")
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 5) {
            field.tap()
            field.typeText("Datepeek")
            sleep(3)
        }
        look("24-gallery-search")
    }

    private func openControlCenter() {
        let from = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.005))
        let to = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.6))
        from.press(forDuration: 0.05, thenDragTo: to)
        sleep(3)
    }

    private func look(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
        let tree = XCTAttachment(string: springboard.debugDescription)
        tree.name = name + "-tree"
        tree.lifetime = .keepAlways
        add(tree)
    }
}
