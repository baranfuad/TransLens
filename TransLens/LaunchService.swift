import Foundation
import ServiceManagement

@MainActor
final class LaunchService {
    static let shared = LaunchService()
    
    private init() {}
    
    var isEnabled: Bool {
        return SMAppService.mainApp.status == .enabled
    }
    
    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            Log.app.error("Failed to \(enabled ? "enable" : "disable") launch at login: \(error)")
        }
    }
    
    func toggle() {
        setEnabled(!isEnabled)
    }
}