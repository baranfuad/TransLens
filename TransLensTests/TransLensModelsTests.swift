import XCTest
@testable import TransLens

@MainActor
final class TransLensModelsTests: XCTestCase {
    
    func testHistoryItemInitialization() {
        let historyItem = HistoryItem(
            sourceText: "Hello",
            translatedText: "Merhaba",
            sourceLang: "en",
            targetLang: "tr",
            engine: "apple"
        )
        
        XCTAssertNotNil(historyItem.id)
        XCTAssertEqual(historyItem.sourceText, "Hello")
        XCTAssertEqual(historyItem.translatedText, "Merhaba")
        XCTAssertEqual(historyItem.sourceLang, "en")
        XCTAssertEqual(historyItem.targetLang, "tr")
        XCTAssertEqual(historyItem.engine, "apple")
    }
    
    func testAppSettingsDefaults() {
        let settings = AppSettings()
        
        XCTAssertEqual(settings.defaultSourceLang, "auto")
        XCTAssertEqual(settings.defaultTargetLang, "en")
        XCTAssertEqual(settings.preferredEngine, "apple")
        XCTAssertTrue(settings.autoCopy)
        XCTAssertFalse(settings.isOnboardingComplete)
    }
    
    func testAppSettingsCustomValues() {
        let settings = AppSettings(
            defaultSourceLang: "en",
            defaultTargetLang: "de",
            preferredEngine: "apple",
            autoCopy: false,
            isOnboardingComplete: true
        )
        
        XCTAssertEqual(settings.defaultSourceLang, "en")
        XCTAssertEqual(settings.defaultTargetLang, "de")
        XCTAssertFalse(settings.autoCopy)
        XCTAssertTrue(settings.isOnboardingComplete)
    }
    
    func testHealthReportIsReady() {
        var report = HealthReport(
            accessibility: .healthy,
            screenRecording: .healthy,
            network: .healthy,
            database: .healthy
        )
        XCTAssertTrue(report.isReady)
        
        report = HealthReport(
            accessibility: .critical("No access"),
            screenRecording: .healthy,
            network: .healthy,
            database: .healthy
        )
        XCTAssertFalse(report.isReady)
        
        report = HealthReport(
            accessibility: .healthy,
            screenRecording: .critical("No screen"),
            network: .healthy,
            database: .healthy
        )
        XCTAssertFalse(report.isReady)
    }
    
    func testHealthStatusEquality() {
        XCTAssertEqual(HealthStatus.healthy, .healthy)
        XCTAssertEqual(HealthStatus.warning("test"), .warning("test"))
        XCTAssertEqual(HealthStatus.critical("error"), .critical("error"))
    }
}