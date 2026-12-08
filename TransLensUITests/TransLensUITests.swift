import XCTest

@MainActor
final class TransLensUITests: XCTestCase {
    
    func testMainWindowLaunches() {
        let app = XCUIApplication()
        app.launch()
        
        XCTAssertTrue(app.windows.count > 0, "Main window should launch")
    }
    
    func testMenuBarIconExists() {
        let app = XCUIApplication()
        app.launch()
        
        XCTAssertTrue(app.menuBars.count > 0, "Menu bar icon should exist")
    }
    
    func testSettingsWindowOpens() {
        let app = XCUIApplication()
        app.launch()
        
        app.menuBars.menuBarItems["openSettings"].click()
        
        XCTAssertTrue(app.windows.count > 1, "Settings window should open")
    }
}