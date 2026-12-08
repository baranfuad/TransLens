import Foundation
import SwiftData

@MainActor
final class HistoryManager {
    static let shared = HistoryManager()
    
    private let maxHistoryItems = 50
    
    private init() {}
    
    func enforceLimit(context: ModelContext) {
        let descriptor = FetchDescriptor<HistoryItem>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        
        guard let items = try? context.fetch(descriptor) else { return }
        
        if items.count > maxHistoryItems {
            let itemsToDelete = items.suffix(from: maxHistoryItems)
            itemsToDelete.forEach { context.delete($0) }
        }
    }
    
    func findDuplicate(context: ModelContext, sourceText: String, sourceLang: String, targetLang: String) -> HistoryItem? {
        let descriptor = FetchDescriptor<HistoryItem>()
        
        guard let items = try? context.fetch(descriptor) else { return nil }
        
        return items.first { $0.sourceText == sourceText && $0.sourceLang == sourceLang && $0.targetLang == targetLang }
    }
    
    func searchHistory(context: ModelContext, query: String) -> [HistoryItem] {
        guard !query.isEmpty else {
            let descriptor = FetchDescriptor<HistoryItem>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
            return (try? context.fetch(descriptor)) ?? []
        }
        
        let lowercasedQuery = query.lowercased()
        let descriptor = FetchDescriptor<HistoryItem>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        
        return items.filter {
            $0.sourceText.lowercased().contains(lowercasedQuery) ||
            $0.translatedText.lowercased().contains(lowercasedQuery)
        }
    }
    
    func filterByLanguagePair(context: ModelContext, sourceLang: String, targetLang: String) -> [HistoryItem] {
        let descriptor = FetchDescriptor<HistoryItem>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        
        return items.filter {
            $0.sourceLang == sourceLang && $0.targetLang == targetLang
        }
    }
    
    func filterByDateRange(context: ModelContext, startDate: Date, endDate: Date) -> [HistoryItem] {
        let descriptor = FetchDescriptor<HistoryItem>(
            predicate: #Predicate<HistoryItem> { item in
                item.timestamp >= startDate && item.timestamp <= endDate
            },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        return (try? context.fetch(descriptor)) ?? []
    }
    
    func exportToJSON(context: ModelContext) -> String {
        let descriptor = FetchDescriptor<HistoryItem>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        
        guard let items = try? context.fetch(descriptor) else { return "[]" }
        
        let exportData = items.map { item in
            [
                "sourceText": item.sourceText,
                "translatedText": item.translatedText,
                "sourceLang": item.sourceLang,
                "targetLang": item.targetLang,
                "timestamp": ISO8601DateFormatter().string(from: item.timestamp),
                "engine": item.engine
            ] as [String: Any]
        }
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        }
        
        return "[]"
    }
    
    func getStatistics(context: ModelContext) -> (total: Int, today: Int, thisMonth: Int) {
        let descriptor = FetchDescriptor<HistoryItem>()
        
        guard let items = try? context.fetch(descriptor) else { return (0, 0, 0) }
        
        let today = Calendar.current.startOfDay(for: Date())
        let thisMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date())) ?? Date()
        
        let todayCount = items.filter { $0.timestamp >= today }.count
        let monthCount = items.filter { $0.timestamp >= thisMonth }.count
        
        return (items.count, todayCount, monthCount)
    }
    
    func suggestLanguagePairs(context: ModelContext, limit: Int = 3) -> [(source: String, target: String, count: Int)] {
        let descriptor = FetchDescriptor<HistoryItem>()
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        
        var pairCounts: [String: Int] = [:]
        
        for item in items {
            let pair = "\(item.sourceLang)_\(item.targetLang)"
            pairCounts[pair, default: 0] += 1
        }
        
        return pairCounts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { pair in
                let parts = pair.key.split(separator: "_")
                return (source: String(parts.first ?? ""), target: String(parts.last ?? ""), count: pair.value)
            }
    }
    
    func getFavoriteItems(context: ModelContext) -> [HistoryItem] {
        let descriptor = FetchDescriptor<HistoryItem>(
            predicate: #Predicate<HistoryItem> { item in
                item.isFavorite == true
            },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
    
    func getFavoriteCount(context: ModelContext) -> Int {
        let descriptor = FetchDescriptor<HistoryItem>(
            predicate: #Predicate<HistoryItem> { item in
                item.isFavorite == true
            }
        )
        return (try? context.fetch(descriptor))?.count ?? 0
    }
    
    func filterByTag(context: ModelContext, tag: String) -> [HistoryItem] {
        let descriptor = FetchDescriptor<HistoryItem>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        return items.filter { $0.tags.contains(tag) }
    }
    
    func getAllTags(context: ModelContext) -> [String] {
        let descriptor = FetchDescriptor<HistoryItem>()
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        
        var tagSet = Set<String>()
        for item in items {
            tagSet.formUnion(item.tags)
        }
        return Array(tagSet).sorted()
    }
    
    func addTag(context: ModelContext, to item: HistoryItem, tag: String) {
        if !item.tags.contains(tag) {
            item.tags.append(tag)
        }
    }
    
    func removeTag(context: ModelContext, from item: HistoryItem, tag: String) {
        item.tags.removeAll { $0 == tag }
    }
    
    func getRecentLanguages(context: ModelContext, limit: Int = 5) -> [(language: String, count: Int)] {
        let descriptor = FetchDescriptor<HistoryItem>()
        
        guard let items = try? context.fetch(descriptor) else { return [] }
        
        var langCounts: [String: Int] = [:]
        
        for item in items {
            langCounts[item.targetLang, default: 0] += 1
        }
        
        return langCounts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { (language: $0.key, count: $0.value) }
    }
}