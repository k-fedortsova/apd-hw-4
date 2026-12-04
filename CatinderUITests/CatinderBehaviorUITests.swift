import XCTest

final class CatinderBehaviorUITests: XCTestCase {
    private func launch(scenario: String = "success", reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_SCENARIO"] = scenario
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }

    func testDiscoveryLoadsAndCyclesThroughFixtureCats() {
        let app = launch()
        let catName = app.staticTexts["cat.name"]

        XCTAssertTrue(catName.waitForExistence(timeout: 8))
        XCTAssertEqual(catName.value as? String, "milo")

        app.buttons["cat.next"].tap()
        let nextCatExpectation = expectation(for: NSPredicate(format: "value == %@", "luna"), evaluatedWith: catName)
        wait(for: [nextCatExpectation], timeout: 8)
        XCTAssertEqual(catName.value as? String, "luna")
    }

    func testFailFirstCanRecoverUsingRetry() {
        let app = launch(scenario: "fail-first")
        XCTAssertTrue(app.staticTexts["cat.error"].waitForExistence(timeout: 8))
        app.buttons["cat.retry"].tap()
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["cat.name"].value as? String, "milo")
    }

    func testFavoriteCanBeSavedAndRemoved() {
        let app = launch()
        let catName = app.staticTexts["cat.name"]
        XCTAssertTrue(catName.waitForExistence(timeout: 8))
        app.buttons["cat.favorite"].tap()
        app.buttons["nav.favorites"].tap()

        XCTAssertTrue(app.staticTexts["favorite.milo"].waitForExistence(timeout: 3))
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 3))
    }

    func testLoadingStateKeepsNavigationAvailable() {
        let app = launch(scenario: "loading")
        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["nav.favorites"].isHittable)
        XCTAssertFalse(app.buttons["cat.next"].isHittable)
        XCTAssertFalse(app.buttons["cat.favorite"].isHittable)
    }

    func testFavoriteSurvivesApplicationRelaunch() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 8))
        app.buttons["cat.favorite"].tap()
        app.terminate()

        app.launchEnvironment.removeValue(forKey: "CATINDER_RESET")
        app.launch()
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorite.milo"].waitForExistence(timeout: 8))
    }

    func testBreedFilterSelectsSiameseCat() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 8))
        app.buttons["breed.siamese"].tap()
        let catName = app.staticTexts["cat.name"]
        let predicate = NSPredicate(format: "value == %@", "luna")
        expectation(for: predicate, evaluatedWith: catName)
        waitForExpectations(timeout: 8)
        XCTAssertEqual(app.staticTexts["breed.selection"].value as? String, "siamese")
    }
}
