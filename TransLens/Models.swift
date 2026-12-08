import Foundation
import SwiftData
import Translation

@Model
final class HistoryItem {
    var sourceText: String
    var translatedText: String
    var sourceLang: String
    var targetLang: String
    var timestamp: Date
    var engine: String
    var isFavorite: Bool
    var notes: String
    var tags: [String]
    
    init(sourceText: String, translatedText: String, sourceLang: String, targetLang: String, engine: String = "apple") {
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.sourceLang = sourceLang
        self.targetLang = targetLang
        self.timestamp = Date()
        self.engine = engine
        self.isFavorite = false
        self.notes = ""
        self.tags = []
    }
}

@Model
final class AppSettings {
    var defaultSourceLang: String
    var defaultTargetLang: String
    var preferredEngine: String
    var autoCopy: Bool
    var isOnboardingComplete: Bool
    var isDarkMode: Bool
    var soundEnabled: Bool
    var accentColorHex: String
    
    init(defaultSourceLang: String = "auto", 
         defaultTargetLang: String = "en", 
         preferredEngine: String = "apple", 
         autoCopy: Bool = true,
         isOnboardingComplete: Bool = false,
         isDarkMode: Bool = false,
         soundEnabled: Bool = true,
         accentColorHex: String = "#5856D6") {
        self.defaultSourceLang = defaultSourceLang
        self.defaultTargetLang = defaultTargetLang
        self.preferredEngine = preferredEngine
        self.autoCopy = autoCopy
        self.isOnboardingComplete = isOnboardingComplete
        self.isDarkMode = isDarkMode
        self.soundEnabled = soundEnabled
        self.accentColorHex = accentColorHex
    }
}

enum TLPermissionType {
    case accessibility
    case screenRecording
    case fullDiskAccess
}

enum HealthStatus: Equatable {
    case healthy
    case warning(String)
    case critical(String)
}

struct HealthReport {
    var accessibility: HealthStatus
    var screenRecording: HealthStatus
    var network: HealthStatus
    var database: HealthStatus
    
    var isReady: Bool {
        if case .critical = accessibility { return false }
        if case .critical = screenRecording { return false }
        return true
    }
}

struct TranslationRequest {
    let id = UUID()
    let text: String
    let source: Language
    let target: Language

    init(text: String, settings: AppSettings?) {
        self.text = text
        source = settings.flatMap { Language(rawValue: $0.defaultSourceLang) } ?? .auto
        let selected = settings.flatMap { Language(rawValue: $0.defaultTargetLang) }
        target = selected.flatMap { $0 == .auto ? nil : $0 } ?? .english
    }

    var configuration: TranslationSession.Configuration {
        let sourceLanguage = source == .auto ? nil : Locale.Language(identifier: source.rawValue)
        return TranslationSession.Configuration(source: sourceLanguage, target: Locale.Language(identifier: target.rawValue))
    }
}
