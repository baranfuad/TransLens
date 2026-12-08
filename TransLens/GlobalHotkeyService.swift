import Foundation
import AppKit
import Carbon.HIToolbox

/// Sistem geneli global kısayollar (Carbon `RegisterEventHotKey`).
///
/// NSEvent global monitor'ün aksine bu yöntem:
///  - Accessibility izni GEREKTİRMEZ (kısayolun kendisi için),
///  - kısayolu YAKALAR (pasif dinleme değil),
///  - hangi uygulamada olursanız olun — masaüstü boşta dahil — güvenilir tetiklenir.
///
/// Kısayollar (basit + boşta + düşük çakışma):
///   ⌃⌘T → seçili metni çevir      ⌃⌘O → ekran yakala + çevir (OCR)
@MainActor
final class GlobalHotkeyService {
    static let shared = GlobalHotkeyService()
    private init() {}

    /// onTrigger'a geçen kimlikler
    static let triggerSelection: Int = 1   // ⌃⌘T
    static let triggerOCR: Int = 2         // ⌃⌘O

    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var eventHandlerRef: EventHandlerRef?
    private var onTrigger: ((Int) -> Void)?
    private var isInstalled = false

    /// Kısayolları BİR KEZ kurar (idempotent — tekrar çağrılırsa yalnız handler tazelenir).
    /// `onTrigger` her zaman MAIN thread'de çağrılır.
    func setupHotkeys(onTrigger: @escaping (Int) -> Void) {
        self.onTrigger = onTrigger
        guard !isInstalled else { return }
        isInstalled = true

        // 1) Tek bir Carbon event handler kur (hotkey basıldığında tetiklenir)
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: OSType(kEventHotKeyPressed))
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { (_, event, userData) -> OSStatus in
            guard let event = event, let userData = userData else { return noErr }
            var hkID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            let service = Unmanaged<GlobalHotkeyService>.fromOpaque(userData).takeUnretainedValue()
            let id = Int(hkID.id)
            // C-callback nonisolated; onTrigger @MainActor. main.async içinde MainActor
            // garantili -> assumeIsolated güvenli (Swift 6 data-race denetimi).
            DispatchQueue.main.async { MainActor.assumeIsolated { service.onTrigger?(id) } }
            return noErr
        }, 1, &eventType, selfPtr, &eventHandlerRef)

        // 2) Kısayolları kaydet — ⌃⌘T (çeviri) ve ⌃⌘O (OCR)
        let mods = UInt32(cmdKey | controlKey)
        registerHotKey(id: UInt32(Self.triggerSelection), keyCode: UInt32(kVK_ANSI_T), modifiers: mods)
        registerHotKey(id: UInt32(Self.triggerOCR),       keyCode: UInt32(kVK_ANSI_O), modifiers: mods)

        NSLog("[GlobalHotkeyService] Kısayollar kuruldu: ⌃⌘T (çeviri) · ⌃⌘O (OCR)")
    }

    private func registerHotKey(id: UInt32, keyCode: UInt32, modifiers: UInt32) {
        var ref: EventHotKeyRef?
        // İmza 'TLNS' — TransLens'e özgü, çakışmasız kimlik alanı
        let hotKeyID = EventHotKeyID(signature: OSType(0x544C4E53), id: id)
        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID,
                                         GetApplicationEventTarget(), 0, &ref)
        if status == noErr {
            hotKeyRefs.append(ref)
        } else {
            NSLog("[GlobalHotkeyService] Kısayol kaydı başarısız (id=\(id), status=\(status))")
        }
    }

    /// Kısayolları ve handler'ı kaldırır (uygulama kapanışında).
    func teardown() {
        for ref in hotKeyRefs where ref != nil { UnregisterEventHotKey(ref!) }
        hotKeyRefs.removeAll()
        if let h = eventHandlerRef { RemoveEventHandler(h); eventHandlerRef = nil }
        isInstalled = false
    }
}
