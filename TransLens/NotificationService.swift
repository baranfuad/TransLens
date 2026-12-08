import Foundation
import UserNotifications

@MainActor
final class NotificationService {
    static let shared = NotificationService()
    
    private let userDefaults = UserDefaults.standard
    private let enabledKey = "translens_notifications_enabled"
    
    var isEnabled: Bool {
        get { userDefaults.bool(forKey: enabledKey) }
        set { userDefaults.set(newValue, forKey: enabledKey) }
    }
    
    private init() {
        if userDefaults.object(forKey: enabledKey) == nil {
            userDefaults.set(true, forKey: enabledKey)
        }
        requestPermission()
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                Log.app.error("Notification permission error: \(error)")
            }
        }
    }
    
    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
    }
    
    func showTranslationComplete(sourceLang: String, targetLang: String) {
        guard isEnabled else { return }
        
        let content = UNMutableNotificationContent()
        let loc = LocalizationService.shared
        content.title = loc.translate("notification.complete")
        let source = sourceLang == "auto" ? loc.translate("language.auto") : loc.locale.localizedString(forLanguageCode: sourceLang) ?? sourceLang
        let target = loc.locale.localizedString(forLanguageCode: targetLang) ?? targetLang
        content.body = "\(source) → \(target)"
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
    
    func showError(_ message: String) {
        guard isEnabled else { return }
        
        let content = UNMutableNotificationContent()
        content.title = LocalizationService.shared.translate("notification.error")
        content.body = message
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}