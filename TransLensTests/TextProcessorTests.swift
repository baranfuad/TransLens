import XCTest
@testable import TransLens

@MainActor
final class TextProcessorTests: XCTestCase {
    
    func testNormalizeText() {
        // normalizeText baş/son boşluk + satır sonlarını trim eder.
        let input = "  Hello World  \n\n"
        let result = TextProcessor.shared.normalizeText(input)
        XCTAssertEqual(result, "Hello World")
    }
    
    func testNormalizeTextRemovesZeroWidthSpace() {
        let input = "Text\u{200B}Test"
        let result = TextProcessor.shared.normalizeText(input)
        XCTAssertEqual(result, "TextTest")
    }
    
    func testPreserveSpecialCharacters() {
        let input = "{code} and [bracket]"
        let result = TextProcessor.shared.preserveSpecialCharacters(in: input)
        XCTAssertTrue(result.contains("<<<SPECIAL"))
    }
    
    func testExtractURLs() {
        let input = "Visit https://example.com for more"
        let urls = TextProcessor.shared.extractURLs(from: input)
        XCTAssertEqual(urls.count, 1)
        XCTAssertEqual(urls[0], "https://example.com")
    }
    
    func testDetectAndPreserveURLs() {
        let input = "Check https://test.com now"
        let result = TextProcessor.shared.detectAndPreserveURLs(in: input)
        XCTAssertEqual(result.urls.count, 1)
        XCTAssertEqual(result.urls[0].url, "https://test.com")
    }
    
    func testIsRTL() {
        XCTAssertTrue(TextProcessor.shared.isRTL(language: "ar"))
        XCTAssertTrue(TextProcessor.shared.isRTL(language: "he"))
        XCTAssertFalse(TextProcessor.shared.isRTL(language: "en"))
        XCTAssertFalse(TextProcessor.shared.isRTL(language: "tr"))
    }

    // teknik sembol koruması (Apple Translation ⌘⌃ bozuyordu)
    func testProtectRestoreTechnicalSymbols() {
        let input = "Press ⌃⌘T to translate"
        let (protected, map) = TextProcessor.shared.protectTechnicalSymbols(input)
        XCTAssertFalse(protected.contains("⌘"))   // semboller placeholder'a alındı
        XCTAssertFalse(protected.contains("⌃"))
        let restored = TextProcessor.shared.restoreTechnicalSymbols(protected, map: map)
        XCTAssertEqual(restored, input)            // geri yükleme birebir
    }

    func testProtectNoSymbolsIsNoOp() {
        let input = "plain text without symbols"
        let (protected, map) = TextProcessor.shared.protectTechnicalSymbols(input)
        XCTAssertEqual(protected, input)
        XCTAssertTrue(map.isEmpty)
    }
}