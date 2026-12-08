import Foundation

@MainActor
final class DraftService {
    static let shared = DraftService()
    
    private let userDefaults = UserDefaults.standard
    private let draftInputKey = "translens_draft_input"
    private let draftOutputKey = "translens_draft_output"
    private let draftTimestampKey = "translens_draft_timestamp"
    
    private init() {}
    
    func saveDraft(input: String, output: String) {
        userDefaults.set(input, forKey: draftInputKey)
        userDefaults.set(output, forKey: draftOutputKey)
        userDefaults.set(Date().timeIntervalSince1970, forKey: draftTimestampKey)
    }
    
    func loadDraft() -> (input: String, output: String, timestamp: Date?) {
        let input = userDefaults.string(forKey: draftInputKey) ?? ""
        let output = userDefaults.string(forKey: draftOutputKey) ?? ""
        let timestampInterval = userDefaults.double(forKey: draftTimestampKey)
        let timestamp = timestampInterval > 0 ? Date(timeIntervalSince1970: timestampInterval) : nil
        return (input, output, timestamp)
    }
    
    func clearDraft() {
        userDefaults.removeObject(forKey: draftInputKey)
        userDefaults.removeObject(forKey: draftOutputKey)
        userDefaults.removeObject(forKey: draftTimestampKey)
    }
    
    func hasRecentDraft(withinSeconds: TimeInterval = 3600) -> Bool {
        let draft = loadDraft()
        guard let timestamp = draft.timestamp else { return false }
        return Date().timeIntervalSince(timestamp) < withinSeconds
    }
}