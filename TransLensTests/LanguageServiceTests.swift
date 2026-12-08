import XCTest
@testable import TransLens

@MainActor
final class LanguageServiceTests: XCTestCase {
    
    func testSystemLanguage() {
        let systemLang = LanguageService.shared.systemLanguage
        XCTAssertFalse(systemLang.isEmpty)
    }
    
    func testSystemLanguageDisplayName() {
        let displayName = LanguageService.shared.systemLanguageDisplayName
        XCTAssertFalse(displayName.isEmpty)
    }
    
    func testLanguageDisplayName() {
        // languageDisplayName sistem locale'ine göre değişir (TR sistemde "İngilizce")
        // -> locale-agnostik: yalnız boş-olmadığını doğrula.
        XCTAssertFalse(LanguageService.shared.languageDisplayName(for: "en").isEmpty)
    }
}