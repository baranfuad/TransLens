import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var settings: [AppSettings]
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var loc = LocalizationService.shared

    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(loc.translate("settings.title"))
                    .font(.headline)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.1))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
                .help(loc.translate("common.close"))
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))
            
            ScrollView {
                Form {
                    Section(loc.translate("settings.langConfig")) {
                        // Tek kaynak: Language enum (hardcoded liste kaldırıldı).
                        Picker(loc.translate("settings.sourceLang"), selection: binding(for: \.defaultSourceLang)) {
                            ForEach(Language.allCases) { lang in
                                Text("\(lang.flag) \(lang == .auto ? loc.translate("language.auto") : lang.displayName)").tag(lang.rawValue)
                            }
                        }
                        // Hedef dil otomatik olamaz -> auto hariç.
                        Picker(loc.translate("settings.targetLang"), selection: binding(for: \.defaultTargetLang)) {
                            ForEach(Language.allCases.filter { $0 != .auto }) { lang in
                                Text("\(lang.flag) \(lang.displayName)").tag(lang.rawValue)
                            }
                        }
                    }
            
            Section(loc.translate("settings.appLanguage")) {
                Picker(loc.translate("settings.appLanguage"), selection: Binding(
                    get: { loc.currentLanguage },
                    set: { loc.setLanguage($0) }
                )) {
                    ForEach(LocalizationService.interfaceLanguages) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                Text(loc.translate("settings.appLanguageNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section(loc.translate("settings.engine")) {
                Text(loc.translate("settings.engineNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section(loc.translate("settings.prefs")) {
                Toggle(loc.translate("settings.autoCopy"), isOn: binding(for: \.autoCopy))
                Text(loc.translate("settings.autoCopyNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section(loc.translate("settings.system")) {
                Toggle(loc.translate("settings.launchAtLogin"), isOn: Binding(
                    get: { LaunchService.shared.isEnabled },
                    set: { LaunchService.shared.setEnabled($0) }
                ))
                Text(loc.translate("settings.launchNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section(loc.translate("settings.appearance")) {
                Toggle(loc.translate("settings.darkMode"), isOn: binding(for: \.isDarkMode))
                Text(loc.translate("settings.darkModeNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section(loc.translate("settings.sound")) {
                Toggle(loc.translate("settings.soundEffects"), isOn: binding(for: \.soundEnabled))
                Text(loc.translate("settings.soundNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section(loc.translate("settings.notifications")) {
                Toggle(loc.translate("settings.translationNotif"), isOn: Binding(
                    get: { NotificationService.shared.isEnabled },
                    set: { NotificationService.shared.setEnabled($0) }
                ))
                Text(loc.translate("settings.notifNote"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(.horizontal)
    }
}
.frame(width: 480, height: 650)
.onAppear {
    // Pencere zaten yaratıldı (onAppear) — helper ilk denemede bulup öne getirir.
    WindowPresenter.bringToFront(id: "custom_settings_window", level: .floating)
}
}
    
    // AppSettings bağlaması. Tek kayıt garantisi App başlangıcında (TransLensApp
    // sharedModelContainer init'i idempotent default-insert yapar) — burada insert
    // ETME: her render'da tetiklenip çoklu kayıt riski yaratıyordu.
    private func binding<T>(for keyPath: ReferenceWritableKeyPath<AppSettings, T>) -> Binding<T> {
        let currentSettings = settings.first ?? AppSettings()
        return Binding(
            get: { currentSettings[keyPath: keyPath] },
            set: { value in
                let stored = settings.first ?? currentSettings
                if stored.modelContext == nil { modelContext.insert(stored) }
                stored[keyPath: keyPath] = value
                try? modelContext.save()
            }
        )
    }
}
