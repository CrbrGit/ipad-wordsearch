import XCTest

final class GameUITests: Driver {
    private func cell(_ app: XCUIApplication, _ i: Int, of size: Int = 10) -> XCUICoordinate {
        element(app, "letters").coordinate(withNormalizedOffset: CGVector(dx: (Double(i % size) + 0.5) / Double(size), dy: (Double(i / size) + 0.5) / Double(size)))
    }
    private func drag(_ app: XCUIApplication, _ from: Int, _ to: Int) { cell(app, from).press(forDuration: 0.05, thenDragTo: cell(app, to)) }

    /// The fixture is a grid of ten by ten with eight words, of which three are found.
    func testAWholeGrid() throws {
        let app = try launch("saved")
        tap(find(app, "continue-easy"))
        wait("three words are found") { self.pill(app, "found") == "3 of 8 words" }
        drag(app, 10, 40)
        XCTAssertEqual(pill(app, "found"), "3 of 8 words", "not quite the word")
        drag(app, 10, 70)
        wait("found by dragging") { self.pill(app, "found") == "4 of 8 words" }
        drag(app, 17, 11)
        wait("found backwards") { self.pill(app, "found") == "5 of 8 words" }
        cell(app, 51).tap()
        cell(app, 55).tap()
        wait("found by two taps") { self.pill(app, "found") == "6 of 8 words" }
        tap(app, "hint")
        usleep(500_000)
        keep("hint")
        drag(app, 31, 36)
        wait("found with a hint") { self.pill(app, "found") == "7 of 8 words" }
        keep("nearly")
        app.terminate()
        app.launchArguments.append("-keeps-data")
        app.launch()
        tap(find(app, "continue-easy"))
        drag(app, 29, 79)
        XCTAssert(element(app, "finish-message").waitForExistence(timeout: 15))
        keep("won")
        keepShow("won-show")
        tap(app, "again")
        wait("a new grid") { self.pill(app, "found") == "0 of 8 words" }
        tap(app, "back")
        pages(app, "Results", "Settings", shot: "en")
    }

    func testTheHardestInFrench() throws {
        let app = try launch(nil, ["-table", "navy"], language: "fr")
        sleep(1)
        keep("play-fr")
        tap(find(app, "daily"))
        XCTAssert(element(app, "letters").waitForExistence(timeout: 10))
        keep("daily-fr")
        tap(app, "back")
        tap(app.buttons["Difficile"])
        tap(find(app, "theme-trees"))
        wait("eighteen words") { self.pill(app, "found") == "0 mots sur 18" }
        sleep(1)
        keep("hard-fr")
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        keep("hard-fr-upright")
        XCTAssert(element(app, "word-17").isHittable)
    }
}
