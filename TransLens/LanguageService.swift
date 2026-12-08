import Foundation
import AppKit

@MainActor
final class LanguageService {
    static let shared = LanguageService()
    
    private init() {}
    
    var systemLanguage: String {
        let locale = Locale.current
        if let languageCode = locale.language.languageCode?.identifier {
            return languageCode
        }
        return "en"
    }
    
    var systemLanguageDisplayName: String {
        let locale = Locale.current
        return locale.localizedString(forLanguageCode: systemLanguage) ?? "English"
    }
    
    var isRTLLanguage: Bool {
        return TextProcessor.rtlLanguages.contains(systemLanguage)
    }
    
    func languageDisplayName(for code: String) -> String {
        let locale = Locale.current
        return locale.localizedString(forLanguageCode: code) ?? code
    }
}