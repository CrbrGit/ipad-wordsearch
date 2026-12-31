import XCTest

/// Drives the real app. Screenshots are kept for review by eye.
@MainActor
class Driver: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    /// `fixture` is a backup file the app begins with.
    func launch(_ fixture: String? = nil, _ extra: [String] = [], language: String = "en") throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(\(language))", "-AppleLocale", language, "-sounds", "NO"] + extra
        if let fixture {
            let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: fixture, withExtension: "json"))
            app.launchEnvironment["GAME_DATA"] = try String(contentsOf: file, encoding: .utf8)
        }
        app.launch()
        XCTAssert(app.wait(for: .runningForeground, timeout: 60))
        return app
    }
    func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    /// The show at the end is really there: with the message at rest, the screen still changes.
    func keepShow(_ name: String) {
        sleep(2)
        let before = XCUIScreen.main.screenshot().pngRepresentation
        keep(name)
        usleep(500_000)
        XCTAssertNotEqual(XCUIScreen.main.screenshot().pngRepresentation, before, "nothing moves on the screen")
    }
    func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    func tap(_ element: XCUIElement, within seconds: TimeInterval = 20) {
        XCTAssert(element.waitForExistence(timeout: seconds), "missing: \(element)")
        element.tap()
    }
    func tap(_ app: XCUIApplication, _ id: String) { tap(element(app, id)) }
    /// Scrolls until it can be touched.
    func find(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        let wanted = element(app, id)
        _ = wanted.waitForExistence(timeout: 20)
        for _ in 0..<6 where !wanted.isHittable { app.swipeUp() }
        return wanted
    }
    func wait(_ text: String, within seconds: TimeInterval = 15, until condition: () -> Bool) {
        let end = Date.now.addingTimeInterval(seconds)
        while !condition(), Date.now < end { usleep(150_000) }
        XCTAssert(condition(), text)
    }
    /// The words of a pill at the top.
    func pill(_ app: XCUIApplication, _ id: String) -> String { element(app, id).label }

    /// The pages without a game, in both languages.
    func pages(_ app: XCUIApplication, _ results: String, _ settings: String, shot: String) {
        tap(app.buttons[results].firstMatch)
        sleep(1)
        keep("\(shot)-results")
        tap(app.buttons[settings].firstMatch)
        XCTAssert(element(app, "create-backup").waitForExistence(timeout: 10))
        keep("\(shot)-settings")
    }
}
