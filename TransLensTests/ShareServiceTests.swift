import XCTest
@testable import TransLens

@MainActor
final class ShareServiceTests: XCTestCase {
    
    func testCopyToClipboard() {
        ShareService.shared.copyToClipboard("Test")
        
        let pasteboard = NSPasteboard.general
        let text = pasteboard.string(forType: .string)
        XCTAssertEqual(text, "Test")
    }
    
    func testCopyWithFormat() {
        let output = ShareService.shared.copyWithFormat(source: "Hello", translated: "Merhaba")
        XCTAssertTrue(output.contains("Hello"))
        XCTAssertTrue(output.contains("Merhaba"))
        XCTAssertTrue(output.contains("TransLens"))
    }
}