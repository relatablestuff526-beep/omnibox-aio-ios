import XCTest

final class OmniBoxSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTabsAndCalculatorEndToEnd() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UI_TESTING"]
        app.launch()

        // Home Dashboard loads
        XCTAssertTrue(app.navigationBars["OmniBox"].waitForExistence(timeout: 8))
        let homeShot = XCTAttachment(screenshot: app.screenshot())
        homeShot.name = "01_Home_Dashboard"
        homeShot.lifetime = .keepAlways
        add(homeShot)

        // Open Scientific Calculator from pinned grid and evaluate 7 + 8 = 15
        let calcTile = app.buttons["pinned_sciCalc"]
        XCTAssertTrue(calcTile.waitForExistence(timeout: 5))
        calcTile.tap()
        XCTAssertTrue(app.navigationBars["Calculator"].waitForExistence(timeout: 5))

        app.buttons["calc_key_7"].tap()
        app.buttons["calc_key_+"].tap()
        app.buttons["calc_key_8"].tap()
        app.buttons["calc_key_="].tap()

        let result = app.staticTexts["calc_result"]
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        XCTAssertEqual(result.label, "15")

        let calcShot = XCTAttachment(screenshot: app.screenshot())
        calcShot.name = "02_Scientific_Calculator"
        calcShot.lifetime = .keepAlways
        add(calcShot)

        // Browse Hubs tab & inspect hubs
        app.tabBars.buttons["Hubs"].tap()
        XCTAssertTrue(app.navigationBars["All Hubs"].waitForExistence(timeout: 5))
        let hubsShot = XCTAttachment(screenshot: app.screenshot())
        hubsShot.name = "03_Hubs_Directory"
        hubsShot.lifetime = .keepAlways
        add(hubsShot)

        // Open Security hub -> Password Gen
        app.buttons["hub_card_Security"].tap()
        XCTAssertTrue(app.navigationBars["Security"].waitForExistence(timeout: 5))
        app.buttons["tool_passwordGen"].tap()
        XCTAssertTrue(app.navigationBars["Password Gen"].waitForExistence(timeout: 5))

        // Open Search tab
        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 5))

        // Open Focus tab
        app.tabBars.buttons["Focus"].tap()
        XCTAssertTrue(app.navigationBars["Focus"].waitForExistence(timeout: 5))

        // Open Settings tab
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        let settingsShot = XCTAttachment(screenshot: app.screenshot())
        settingsShot.name = "04_Settings"
        settingsShot.lifetime = .keepAlways
        add(settingsShot)
    }
}
