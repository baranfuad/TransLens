import XCTest
import SwiftData
@testable import TransLens

@MainActor
final class HistoryManagerTests: XCTestCase {
    
    func testEnforceLimit() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: HistoryItem.self, configurations: config)
        let context = container.mainContext
        
        for i in 0..<60 {
            let item = HistoryItem(sourceText: "Test \(i)", translatedText: "Test \(i)", sourceLang: "en", targetLang: "tr")
            context.insert(item)
        }
        
        HistoryManager.shared.enforceLimit(context: context)
        
        let descriptor = FetchDescriptor<HistoryItem>()
        let count = try context.fetch(descriptor).count
        XCTAssertEqual(count, 50)
    }
    
    func testFindDuplicate() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: HistoryItem.self, configurations: config)
        let context = container.mainContext
        
        let item1 = HistoryItem(sourceText: "Hello", translatedText: "Merhaba", sourceLang: "en", targetLang: "tr")
        context.insert(item1)
        
        let duplicate = HistoryManager.shared.findDuplicate(context: context, sourceText: "Hello", sourceLang: "en", targetLang: "tr")
        XCTAssertNotNil(duplicate)
        XCTAssertNil(HistoryManager.shared.findDuplicate(context: context, sourceText: "Hello", sourceLang: "auto", targetLang: "tr"))
        XCTAssertNil(HistoryManager.shared.findDuplicate(context: context, sourceText: "Hello", sourceLang: "en", targetLang: "fr"))
        
        let notDuplicate = HistoryManager.shared.findDuplicate(context: context, sourceText: "Not exists", sourceLang: "en", targetLang: "tr")
        XCTAssertNil(notDuplicate)
    }
    
    func testSearchHistory() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: HistoryItem.self, configurations: config)
        let context = container.mainContext
        
        let item = HistoryItem(sourceText: "Hello World", translatedText: "Merhaba Dunya", sourceLang: "en", targetLang: "tr")
        context.insert(item)
        
        let results = HistoryManager.shared.searchHistory(context: context, query: "World")
        XCTAssertEqual(results.count, 1)
    }
    
    func testExportToJSON() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: HistoryItem.self, configurations: config)
        let context = container.mainContext
        
        let item = HistoryItem(sourceText: "Test", translatedText: "Test2", sourceLang: "en", targetLang: "tr")
        context.insert(item)
        
        let json = HistoryManager.shared.exportToJSON(context: context)
        XCTAssertTrue(json.contains("Test"))
        XCTAssertTrue(json.contains("Test2"))
    }
}