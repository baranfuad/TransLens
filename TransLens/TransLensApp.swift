import SwiftUI
import SwiftData
import AppKit

@main
struct TransLensApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Query private var settings: [AppSettings]
    @ObservedObject private var healthService = HealthCheckService.shared
    
    @ObservedObject private var loc = LocalizationService.shared
    @State private var showOnboarding = false
    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            HistoryItem.self,
            AppSettings.self
        ])
        do {
            let directory = URL.applicationSupportDirectory.appending(path: "com.baranfuad.translens", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let configuration = ModelConfiguration(schema: schema, url: directory.appending(path: "default.store"))
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = container.mainContext
            if try context.fetchCount(FetchDescriptor<AppSettings>()) == 0 {
                context.insert(AppSettings())
                try context.save()
            }
            return container
        } catch {
            Log.app.error("Could not open the TransLens store: \(error). Using temporary storage.")
            let memoryConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let memory = try? ModelContainer(for: schema, configurations: [memoryConfig]) {
                return memory
            }
            fatalError("SwiftData bellek-içi dahi başlatılamadı.")
        }
    }()
    
    private var colorScheme: ColorScheme? {
        guard let setting = settings.first, setting.isDarkMode else { return nil }
        return .dark
    }
    
    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .modelContainer(sharedModelContainer)
                .preferredColorScheme(colorScheme)
                .environment(\.locale, loc.locale)
        } label: {
            // Label her zaman render edilir (menü içeriği lazy'nin aksine) —
            // hotkey işleyicisini buraya bağlamak güvenilir.
            MenuBarIcon(status: healthService.report.network)
                .onReceive(loc.$currentLanguage.dropFirst()) { _ in
                    // Published emits before the new language is stored.
                    Task { @MainActor in
                        for window in NSApp.windows {
                            switch window.identifier?.rawValue {
                            case "custom_settings_window": window.title = loc.translate("settings.title")
                            case "onboarding_window": window.title = loc.translate("onboarding.welcome.title")
                            case "about_window": window.title = loc.translate("menu.about")
                            default: break
                            }
                        }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .hotkeyPressed)) { note in
                    if let id = note.object as? Int { handleHotkey(id) }
                }
                .task {
                    // Açılışta izin kontrolü — eksikse onboarding aç. Label garantili
                    // render edilir (hotkey işleyicisi de burada), .task güvenilir tetiklenir.
                    checkPermissionsOnLaunch()
                }
        }
        .menuBarExtraStyle(.menu)

        Window("TransLens", id: "translation_window") {
            MainPopupView()
                .modelContainer(sharedModelContainer)
                .preferredColorScheme(colorScheme)
                .environment(\.locale, loc.locale)
                .onAppear {
                    if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "translation_window" }) {
                        window.titleVisibility = .hidden
                        window.titlebarAppearsTransparent = true
                        window.styleMask.insert(.fullSizeContentView)
                        window.isMovableByWindowBackground = true
                        // Pencere pozisyonunu hatırla (native). İlk açılışta kayıt yok ->
                        // .defaultPosition(.center); sonraki açılışlar kapanıştaki konumu alır.
                        window.setFrameAutosaveName("TransLensTranslationWindow")
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        
        Window(Text(loc.translate("onboarding.welcome.title")), id: "onboarding_window") {
            OnboardingView(isPresented: $showOnboarding)
                .modelContainer(sharedModelContainer)
                .environment(\.locale, loc.locale)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        
        Window(Text(loc.translate("settings.title")), id: "custom_settings_window") {
            SettingsView()
                .modelContainer(sharedModelContainer)
                .preferredColorScheme(colorScheme)
                .environment(\.locale, loc.locale)
                .onAppear {
                    if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "custom_settings_window" }) {
                        window.setFrameAutosaveName("TransLensSettingsWindow")
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window(Text(loc.translate("menu.about")), id: "about_window") {
            AboutView()
                .preferredColorScheme(colorScheme)
                .environment(\.locale, loc.locale)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button(loc.translate("menu.settings")) {
                    openSettingsWindow()
                }
                .keyboardShortcut(",", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button(loc.translate("command.selection")) {
                    openTranslationWindow(mode: .selection)
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])
            }
        }
    }
    
    private func openSettingsWindow() {
        openWindow(id: "custom_settings_window")
        WindowPresenter.bringToFront(id: "custom_settings_window", level: .floating)
    }
    
    enum TranslationMode {
        case normal
        case selection
        case ocr
    }
    
    private func openTranslationWindow(mode: TranslationMode = .normal) {
        // Niyet ÖNCE alınır (seçili metin kaynak app öndeyken), pencere sonra açılır.
        let text: String? = mode == .selection ? AccessibilityService.shared.getSelectedText() : nil
        if let text, !text.isEmpty {
            PopupRouter.shared.pending = .fill(text)
        } else if mode == .ocr {
            PopupRouter.shared.pending = .ocr
        }
        openWindow(id: "translation_window")
        WindowPresenter.bringToFront(id: "translation_window", level: .mainMenu + 1)
    }
    
    @Environment(\.openWindow) private var openWindow
    
    private func checkPermissionsOnLaunch() {
        healthService.runFullCheck()
        if !healthService.report.isReady {
            showOnboarding = true
            openWindow(id: "onboarding_window")
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    /// Global kısayol tetiklendiğinde: pencereyi aç (yoksa) ve ilgili işlemi başlat.
    /// AppDelegate hotkey'i kurar → `.hotkeyPressed` bildirimi → label bunu alır → burası.
    private func handleHotkey(_ triggerId: Int) {
        // 1) ÖNCE seçili metni al — kaynak uygulama HÂLÂ ÖNDE iken.
        //    Kritik: pencereyi/aktivasyonu önce yaparsak TransLens öne gelir ve
        //    getSelectedText kaynağı değil TransLens'in kendi eski metnini okur.
        // 2) Niyeti set et — View ne zaman hazır olursa okur (asyncAfter/sleep gerekmez).
        if triggerId == GlobalHotkeyService.triggerSelection {
            let extractedText = AccessibilityService.shared.getSelectedText()
            PopupRouter.shared.pending = .translateSelection(extractedText)
        } else if triggerId == GlobalHotkeyService.triggerOCR {
            PopupRouter.shared.pending = .ocr
        }

        // 3) Pencereyi aç (yoksa) + öne getir
        if NSApp.windows.first(where: { $0.identifier?.rawValue == "translation_window" }) == nil {
            openWindow(id: "translation_window")
        }
        WindowPresenter.bringToFront(id: "translation_window", level: .mainMenu + 1)
    }
}

// MARK: - App Delegate — uygulama açılır açılmaz garantili kurulum
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        // Global kısayolları BURADA kur: MenuBarExtra .onAppear lazy'ydi (menüye
        // tıklanana kadar tetiklenmiyordu). applicationDidFinishLaunching garantili.
        GlobalHotkeyService.shared.setupHotkeys { id in
            NotificationCenter.default.post(name: .hotkeyPressed, object: id)
        }
    }
    func applicationWillTerminate(_ notification: Notification) {
        GlobalHotkeyService.shared.teardown()
    }
}

extension Notification.Name {
    static let hotkeyPressed = Notification.Name("hotkeyPressed")
}

struct MenuBarIcon: View {
    let status: HealthStatus

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "character.bubble.fill")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.indigo)

            if case .warning = status {
                Circle()
                    .fill(.orange)
                    .frame(width: 6, height: 6)
            }
        }
    }
}

// MARK: - Popup niyet yolu — tek deterministik kanal (NotificationCenter + asyncAfter yerine)
/// Çeviri penceresine iletilecek niyet. Sorun: `NotificationCenter.post` fire-and-forget
/// — pencere/View henüz abone değilse bildirim kaçar, eski kod bunu `asyncAfter` sabit
/// gecikmesiyle tahmin ediyordu (race/flicker). `@Published` niyet ise Combine yeni
/// aboneye MEVCUT değeri verir: intent önce set edilir, View ne zaman hazır olursa (yeni
/// açıldıysa onReceive kurulunca, açıksa hemen) okur → timing tahmini gerekmez.
enum PopupIntent: Equatable {
    case fill(String)                  // metni koy + çevir
    case translateSelection(String?)   // seçili metin (kaynak app öndeyken alınmış)
    case ocr                           // ekran OCR
}

@MainActor
final class PopupRouter: ObservableObject {
    static let shared = PopupRouter()
    private init() {}
    @Published var pending: PopupIntent?
}

// MARK: - Pencere sunumu — tek yol (tekrarlanan asyncAfter hack'inin yerine)
/// Verilen id'li pencereyi öne getirir. `openWindow(id:)` pencereyi bir sonraki
/// runloop'ta yaratır → aynı turda `NSApp.windows` içinde henüz görünmez. Sabit
/// `asyncAfter(0.2)` gecikmesi yerine pencere görünene kadar kısa aralıklarla
/// dener: hazır olur olmaz öne gelir (flicker/race yok), gereksiz bekleme yok.
/// Çağıran taraf önce `openWindow(id:)` yapar, sonra bunu çağırır (openWindow
/// zaten-açık tek-örnek pencerede idempotenttir).
enum WindowPresenter {
    @MainActor
    static func bringToFront(id: String, level: NSWindow.Level = .normal, attempts: Int = 12) {
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == id }) {
            window.level = level
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        guard attempts > 0 else { return }
        DispatchQueue.main.async {
            bringToFront(id: id, level: level, attempts: attempts - 1)
        }
    }
}
