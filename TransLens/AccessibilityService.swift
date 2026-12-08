import Foundation
import AppKit
import Carbon.HIToolbox
import ApplicationServices

@MainActor
final class AccessibilityService {
    static let shared = AccessibilityService()
    private init() {}

    /// Öndeki (aktif) uygulamanın adı.
    func getActiveAppName() -> String {
        NSWorkspace.shared.frontmostApplication?.localizedName ?? "macOS"
    }

    /// Aktif uygulamadaki seçili metni HER SEFERİNDE TAZE alır (CMD+C simülasyonu).
    ///
    /// Neden clipboard, neden AX değil: `kAXSelectedText` çoğu Electron/web tabanlı
    /// uygulamada (Claude Desktop, tarayıcılar, VS Code…) çalışmaz veya eski değer döner.
    /// Clipboard yöntemi her uygulamada çalışır. Panoyu KORUR: eski içerik geri yüklenir.
    func getSelectedText() -> String? {
        // İzin yoksa sistem iznini iste (kullanıcı Erişilebilirlik'e ekler) ve çık.
        guard AXIsProcessTrusted() else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            return nil
        }

        let pb = NSPasteboard.general
        let savedString = pb.string(forType: .string)   // eski panoyu sakla
        let beforeCount = pb.changeCount

        // Taze CMD+C gönder (düşük seviye HID tap — Electron dahil güvenilir)
        let src = CGEventSource(stateID: .combinedSessionState)
        let keyC = CGKeyCode(kVK_ANSI_C)
        let down = CGEvent(keyboardEventSource: src, virtualKey: keyC, keyDown: true)
        down?.flags = .maskCommand
        let up = CGEvent(keyboardEventSource: src, virtualKey: keyC, keyDown: false)
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)

        // Panonun GÜNCELLENMESİNİ bekle (max ~0.3s). Değişmezse = seçim yok.
        var copied: String? = nil
        for _ in 0..<20 {
            usleep(15_000) // 15 ms
            if pb.changeCount != beforeCount {
                copied = pb.string(forType: .string)
                break
            }
        }

        // Kullanıcının panosunu ezme: eski içeriği geri yükle.
        pb.clearContents()
        if let savedString = savedString {
            pb.setString(savedString, forType: .string)
        }

        // Boşsa nil döndür ("seçili metin bulunamadı" gösterilsin).
        if let copied = copied, !copied.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return copied
        }
        return nil
    }
}
