import XCTest
@testable import TransLens

@MainActor
final class DraftServiceTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // XCTest calls setUp on the main thread.
        MainActor.assumeIsolated {
            DraftService.shared.clearDraft()
        }
    }
    
    func testSaveAndLoadDraft() {
        DraftService.shared.saveDraft(input: "Hello", output: "Merhaba")
        
        let draft = DraftService.shared.loadDraft()
        XCTAssertEqual(draft.input, "Hello")
        XCTAssertEqual(draft.output, "Merhaba")
        XCTAssertNotNil(draft.timestamp)
    }
    
    func testClearDraft() {
        DraftService.shared.saveDraft(input: "Test", output: "Test2")
        DraftService.shared.clearDraft()
        
        let draft = DraftService.shared.loadDraft()
        XCTAssertEqual(draft.input, "")
        XCTAssertEqual(draft.output, "")
        XCTAssertNil(draft.timestamp)
    }
    
    func testHasRecentDraft() {
        DraftService.shared.saveDraft(input: "Test", output: "Test2")
        XCTAssertTrue(DraftService.shared.hasRecentDraft(withinSeconds: 3600))
        XCTAssertFalse(DraftService.shared.hasRecentDraft(withinSeconds: 0))
    }
}