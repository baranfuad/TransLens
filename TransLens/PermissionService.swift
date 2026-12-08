import Foundation
import AppKit
import ApplicationServices
import Combine

/// İzin durumlarını yönetir. Sürekli timer YOK (boşta CPU yakmaz); durum
/// yalnızca ihtiyaç anında `refresh()` ile güncellenir. Otomatik relaunch YOK
/// (kullanıcı onayı olmadan uygulamayı kapatıp açmak sürpriz davranıştı).
@MainActor
final class PermissionService: ObservableObject {
    static let shared = PermissionService()

    @Published var isAccessibilityGranted: Bool = false
    @Published var isScreenRecordingGranted: Bool = false

    private init() {
        refresh()
    }

    /// İzin durumlarını anlık okur (onboarding açılışında / kullanıcı işlemi sonrası çağrılır).
    func refresh() {
        isAccessibilityGranted = AXIsProcessTrusted()
        isScreenRecordingGranted = CGPreflightScreenCaptureAccess()
    }

    /// Erişilebilirlik iznini ister (sistem promptu). Kullanıcı Ayarlar'da verir.
    func requestAccessibility() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    /// Ekran kaydı iznini ister (sistem promptu).
    func requestScreenRecording() {
        CGRequestScreenCaptureAccess()
    }
}
