import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HistoryItem.timestamp, order: .reverse) private var history: [HistoryItem]

    @Environment(\.openWindow) private var openWindow
    @ObservedObject private var loc = LocalizationService.shared

    var body: some View {
        Group {
            Button(loc.translate("menu.open")) {
                openTranslationWindow()
            }

            Divider()

            Button(loc.translate("menu.capture")) {
                openTranslationWindow(mode: .ocr)
            }

            Divider()

            Menu(loc.translate("menu.recent")) {
                let recentItems = history.prefix(10)
                if recentItems.isEmpty {
                    Text(loc.translate("menu.noHistory")).disabled(true)
                } else {
                    ForEach(Array(recentItems.enumerated()), id: \.element.id) { index, item in
                        Menu {
                            Button("\(loc.translate("menu.source")): \(item.sourceText.prefix(50))") {}
                                .disabled(true)
                            Button("\(loc.translate("menu.translation")): \(item.translatedText.prefix(50))") {}
                                .disabled(true)
                            Divider()
                            Button(loc.translate("menu.useThis")) {
                                openTranslationWindow(with: item.sourceText)
                            }
                            Button(loc.translate("menu.delete"), role: .destructive) {
                                deleteItem(item)
                            }
                            Divider()
                            Button(item.isFavorite ? loc.translate("menu.unfavorite") : loc.translate("menu.favorite"), role: .destructive) {
                                toggleFavorite(item)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    if item.isFavorite {
                                        Image(systemName: "star.fill")
                                            .font(.system(size: 8))
                                            .foregroundColor(.yellow)
                                    }
                                    Text(item.sourceText.prefix(25) + (item.sourceText.count > 25 ? "..." : ""))
                                        .font(.system(size: 12))
                                }
                                .lineLimit(1)
                                Text(item.translatedText.prefix(25) + (item.translatedText.count > 25 ? "..." : ""))
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }

                    Divider()

                    Button(loc.translate("menu.clearHistory"), role: .destructive) {
                        clearAllHistory()
                    }
                }
            }

            Divider()

            Button(loc.translate("menu.permissions")) {
                openAccessibilitySettings()
            }

            Button(loc.translate("menu.about")) {
                openWindow(id: "about_window")
            }

            Button(loc.translate("menu.settings")) {
                openSettings()
            }
            .accessibilityIdentifier("openSettings")

            Divider()

            Button(loc.translate("menu.quit")) {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        }
    }

    private func openSettings() {
        openWindow(id: "custom_settings_window")
        WindowPresenter.bringToFront(id: "custom_settings_window", level: .floating)
    }

    enum WindowMode {
        case normal, selection, ocr
    }

    private func openTranslationWindow(mode: WindowMode = .normal, with text: String? = nil) {
        // Niyeti önce set et — View hazır olunca okur (asyncAfter gerekmez).
        if let text = text {
            PopupRouter.shared.pending = .fill(text)
        } else {
            switch mode {
            case .selection: PopupRouter.shared.pending = .translateSelection(nil)
            case .ocr: PopupRouter.shared.pending = .ocr
            case .normal: break
            }
        }
        openWindow(id: "translation_window")
        WindowPresenter.bringToFront(id: "translation_window", level: .mainMenu + 1)
    }

    private func clearAllHistory() {
        let alert = NSAlert()
        alert.messageText = loc.translate("history.clearTitle")
        alert.informativeText = loc.translate("history.clearMessage")
        alert.alertStyle = .warning
        alert.addButton(withTitle: loc.translate("menu.delete"))
        alert.addButton(withTitle: loc.translate("common.cancel"))

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            do {
                try modelContext.delete(model: HistoryItem.self)
                NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            } catch {
                Log.app.error("Failed to clear history: \(error)")
            }
        }
    }

    private func deleteItem(_ item: HistoryItem) {
        modelContext.delete(item)
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    private func toggleFavorite(_ item: HistoryItem) {
        item.isFavorite.toggle()
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
