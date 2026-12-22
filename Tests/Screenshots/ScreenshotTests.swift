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
        XCUIDevice.shared.press(.home)
        sleep(2)
        openControlCenter()
        springboard.buttons["コントロールを追加"].firstMatch.tap()
        sleep(2)
        addControl(10)
        addControl(20)
        // Make the first one larger: drag its bottom right corner
        let from = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.268, dy: 0.172))
        let to = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.172))
        from.press(forDuration: 0.3, thenDragTo: to)
        sleep(2)
        look("30-resized")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.86)).tap()
        sleep(2)
        look("31-done")
    }

    private func addControl(_ n: Int) {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.916)).tap()
        sleep(3)
        look("\(n)-gallery")
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("Datepeek")
            sleep(3)
        }
        look("\(n + 1)-search")
        let found = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "今日の日付")).firstMatch
        if found.exists { found.tap() } else {
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.32)).tap()
        }
        sleep(3)
        look("\(n + 2)-added")
    }

    func testBWidget() {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.press(.home)
        sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        sleep(2)
        springboard.buttons["編集"].firstMatch.tap()
        sleep(2)
        springboard.buttons["ウィジェットを追加"].firstMatch.tap()
        let field = springboard.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Datepeek")
        sleep(3)
        springboard.cells["Datepeek"].firstMatch.tap()
        sleep(3)
        look("40-widget")
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS %@", "ウィジェットを追加")).firstMatch
        if add.exists { add.tap() }
        sleep(3)
        look("41-widget-added")
        XCUIDevice.shared.press(.home)
        sleep(2)
        look("42-home")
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
