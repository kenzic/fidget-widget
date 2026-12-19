import XCTest

final class FidgetUITests: XCTestCase {
    func testPlay() {
        let app = XCUIApplication()
        app.launch()
        for name in ["Spin","Pop","Flick","Bounce","Ratchet","Click"] {
            app.buttons["dock." + name].tap()
            let toy = app.buttons["play." + name]
            XCTAssertTrue(toy.waitForExistence(timeout: 3))
            let untouched = toy.screenshot().pngRepresentation
            let start = toy.coordinate(withNormalizedOffset: CGVector(dx: 0.22, dy: 0.38))
            start.press(forDuration: 0.06, thenDragTo: toy.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.38)))
            toy.tap()
            if ["Spin","Pop","Ratchet"].contains(name) {
                XCTAssertTrue(untouched != toy.screenshot().pngRepresentation, "Expected the gesture to change " + name)
            }
            if name == "Pop" { app.buttons["Refill"].tap() }
            if name == "Bounce" { app.buttons["Rubber"].tap() }
            let capture = XCTAttachment(screenshot: app.screenshot())
            capture.name = name
            capture.lifetime = .keepAlways
            add(capture)
        }
        let mute = app.buttons["Mute sounds"]
        if mute.exists { mute.tap() }
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["play.Click"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Enable sounds"].exists)
        app.buttons["Enable sounds"].tap()
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.sliders["Haptic strength"].exists)
        app.buttons["Done"].tap()
        app.buttons["All toys"].tap()
        app.buttons["choose.Spin"].tap()
        XCTAssertTrue(app.buttons["play.Spin"].waitForExistence(timeout: 3))
        app.buttons["Previous toy"].tap()
        XCTAssertTrue(app.buttons["play.Click"].exists)
        app.buttons["Next toy"].tap()
        XCTAssertTrue(app.buttons["play.Spin"].exists)
    }
}
