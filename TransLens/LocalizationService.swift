import Foundation

enum Language: String, CaseIterable, Identifiable {
    case auto = "auto"
    case english = "en"
    case turkish = "tr"
    case french = "fr"
    case german = "de"
    case spanish = "es"
    case italian = "it"
    case russian = "ru"
    case chinese = "zh"
    case japanese = "ja"
    case arabic = "ar"
    case portuguese = "pt"
    case korean = "ko"
    
    var id: String { rawValue }
    
    /// Dilin kendi dilindeki adı (endonym) — dil seçicilerde standart.
    var displayName: String {
        switch self {
        case .auto: return "Auto"
        case .english: return "English"
        case .turkish: return "Türkçe"
        case .german: return "Deutsch"
        case .french: return "Français"
        case .spanish: return "Español"
        case .italian: return "Italiano"
        case .russian: return "Русский"
        case .chinese: return "中文"
        case .japanese: return "日本語"
        case .arabic: return "العربية"
        case .portuguese: return "Português"
        case .korean: return "한국어"
        }
    }

    var isRTL: Bool {
        switch self {
        case .arabic: return true
        default: return false
        }
    }

    var flag: String {
        switch self {
        case .auto: return "🌐"
        case .english: return "🇬🇧"
        case .turkish: return "🇹🇷"
        case .german: return "🇩🇪"
        case .french: return "🇫🇷"
        case .spanish: return "🇪🇸"
        case .italian: return "🇮🇹"
        case .russian: return "🇷🇺"
        case .chinese: return "🇨🇳"
        case .japanese: return "🇯🇵"
        case .arabic: return "🇸🇦"
        case .portuguese: return "🇵🇹"
        case .korean: return "🇰🇷"
        }
    }
}

@MainActor
final class LocalizationService: ObservableObject {
    static let shared = LocalizationService()

    static let interfaceLanguages: [Language] = [.english, .french, .turkish]
    private let userDefaults: UserDefaults
    private let languageKey = "translens_ui_language"
    @Published private(set) var currentLanguage: Language

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let stored = userDefaults.string(forKey: languageKey).flatMap(Language.init(rawValue:))
        currentLanguage = stored.flatMap { Self.interfaceLanguages.contains($0) ? $0 : nil } ?? .english
    }

    func setLanguage(_ language: Language) {
        guard Self.interfaceLanguages.contains(language) else { return }
        currentLanguage = language
        userDefaults.set(language.rawValue, forKey: languageKey)
    }

    var locale: Locale { Locale(identifier: currentLanguage.rawValue) }

    func translate(_ key: String) -> String {
        guard let entry = Self.strings[key] else { return key }
        switch currentLanguage {
        case .french: return entry.fr
        case .turkish: return entry.tr
        default: return entry.en
        }
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: translate(key), locale: locale, arguments: arguments)
    }

    static let strings: [String: (en: String, fr: String, tr: String)] = [
        "menu.open": ("Open TransLens", "Ouvrir TransLens", "TransLens'i Aç"),
        "menu.capture": ("Capture Screen", "Capturer l’écran", "Ekranı Yakala"),
        "menu.recent": ("Recent Translations", "Traductions récentes", "Son Çeviriler"),
        "menu.noHistory": ("No history yet", "Aucune traduction pour le moment", "Henüz geçmiş yok"),
        "menu.useThis": ("Use This", "Utiliser ce texte", "Bunu Kullan"),
        "menu.delete": ("Delete", "Supprimer", "Sil"),
        "menu.favorite": ("Favorite", "Ajouter aux favoris", "Favori"),
        "menu.unfavorite": ("Unfavorite", "Retirer des favoris", "Favoriden Çıkar"),
        "menu.clearHistory": ("Clear History", "Effacer l’historique", "Geçmişi Temizle"),
        "menu.permissions": ("Open Permission Settings", "Ouvrir les réglages des autorisations", "İzin Ayarlarını Aç"),
        "menu.about": ("About TransLens", "À propos de TransLens", "TransLens Hakkında"),
        "menu.settings": ("Settings…", "Réglages…", "Ayarlar…"),
        "menu.quit": ("Quit TransLens", "Quitter TransLens", "TransLens'ten Çık"),
        "menu.source": ("Source", "Source", "Kaynak"),
        "menu.translation": ("Translation", "Traduction", "Çeviri"),
        "settings.appLanguage": ("App Language", "Langue de l’interface", "Uygulama Dili"),
        "settings.appLanguageNote": ("Choose the interface language independently of the translation languages.", "La langue de l’interface peut être choisie indépendamment des langues de traduction.", "Arayüz dilini çeviri dillerinden bağımsız seçebilirsiniz."),
        "history.clearTitle": ("Clear History?", "Effacer l’historique ?", "Geçmiş Silinsin mi?"),
        "history.clearMessage": ("This cannot be undone. All history will be deleted.", "Toutes les traductions de l’historique seront définitivement supprimées.", "Bu işlem geri alınamaz. Tüm geçmiş silinecek."),
        "common.cancel": ("Cancel", "Annuler", "İptal"),
        "main.sourceText": ("Source Text", "Texte source", "Kaynak Metin"),
        "main.result": ("Translation", "Traduction", "Çeviri Sonucu"),
        "main.placeholderShort": ("Enter text to translate…", "Saisissez le texte à traduire…", "Çeviri için metin girin…"),
        "main.placeholder": ("Enter text or pick a feature…", "Saisissez du texte ou choisissez une fonction…", "Çeviri için metin girin veya bir özellik seçin…"),
        "main.translate": ("Translate Now", "Traduire", "Şimdi Çevir"),
        "main.copy": ("Copy", "Copier", "Kopyala"),
        "main.share": ("Share", "Partager", "Paylaş"),
        "main.compare": ("Compare", "Comparer", "Karşılaştır"),
        "main.favorite": ("Favorite", "Ajouter aux favoris", "Favori"),
        "main.undo": ("Undo", "Annuler la dernière traduction", "Geri Al"),
        "error.charLimit": ("Character limit exceeded (%d). Please shorten the text.", "Limite de caractères dépassée (%d). Veuillez raccourcir le texte.", "Karakter limiti aşıldı (%d). Lütfen metni kısaltın."),
        "error.sourceUnsupported": ("This source language is unsupported.", "Cette langue source n’est pas prise en charge.", "Bu kaynak dil desteklenmiyor."),
        "error.targetUnsupported": ("This target language is unsupported.", "Cette langue cible n’est pas prise en charge.", "Bu hedef dil desteklenmiyor."),
        "error.pairUnsupported": ("This language pair is unsupported.", "Cette combinaison de langues n’est pas prise en charge.", "Bu dil çifti desteklenmiyor."),
        "error.identify": ("Couldn’t identify the language. Choose a source language in Settings.", "Impossible de détecter la langue. Choisissez une langue source dans les réglages.", "Dil algılanamadı. Ayarlar’dan bir kaynak dil seçin."),
        "error.empty": ("Enter some text to translate.", "Saisissez du texte à traduire.", "Çevirmek için metin girin."),
        "error.translateFailed": ("Translation failed.", "La traduction a échoué.", "Çeviri başarısız oldu."),
        "error.captureFailed": ("Could not capture the screen.", "Impossible de capturer l’écran.", "Ekran yakalanamadı."),
        "error.ocrFailed": ("No text found. The screenshot must be clear.", "Aucun texte détecté. Vérifiez que la capture est lisible.", "Metin okunamadı. Ekran görüntüsü net olmalıdır."),
        "error.noSelection": ("No selected text found. Select text and try again.", "Aucun texte sélectionné. Sélectionnez du texte et réessayez.", "Seçili metin bulunamadı. Lütfen metni seçip tekrar deneyin."),
        "onboarding.welcome.title": ("Welcome to TransLens", "Bienvenue dans TransLens", "TransLens'e Hoş Geldiniz"),
        "onboarding.welcome.desc": ("Professional translation right from your menu bar.", "Traduisez du texte depuis la barre des menus.", "Menü çubuğunuzdan doğrudan profesyonel çeviri."),
        "onboarding.accessibility.title": ("Accessibility", "Accessibilité", "Erişilebilirlik"),
        "onboarding.accessibility.desc": ("Required to translate selected text via shortcut (⌃⌘T).", "Cette autorisation permet de traduire le texte sélectionné à l’aide du raccourci clavier (⌃⌘T).", "Seçili metni kısayolla (⌃⌘T) çevirmek için gereklidir."),
        "onboarding.screen.title": ("Screen Recording", "Enregistrement de l’écran", "Ekran Kaydı"),
        "onboarding.screen.desc": ("Required to read and translate on-screen text (⌃⌘O).", "Cette autorisation permet de lire et de traduire le texte à l’écran à l’aide du raccourci clavier (⌃⌘O).", "Ekrandaki metni okuyup çevirmek (⌃⌘O) için gereklidir."),
        "onboarding.granted": ("Permission granted", "Autorisation accordée", "İzin Verildi"),
        "onboarding.required": ("Permission required", "Autorisation requise", "İzin Gerekli"),
        "onboarding.grant": ("Grant Access", "Autoriser l’accès", "Erişim Ver"),
        "onboarding.allDone.title": ("All permissions granted!", "Toutes les autorisations sont accordées", "Tüm izinler verildi!"),
        "onboarding.allDone.desc": ("You can continue with ‘Start’.", "Cliquez sur « Démarrer » pour continuer.", "‘Başlat’ ile devam edebilirsiniz."),
        "onboarding.back": ("Back", "Retour", "Geri"),
        "onboarding.next": ("Next", "Suivant", "İleri"),
        "onboarding.start": ("Start", "Démarrer", "Başlat"),
        "settings.title": ("Settings", "Réglages", "Ayarlar"),
        "settings.langConfig": ("Language Configuration", "Langues de traduction", "Dil Yapılandırması"),
        "settings.sourceLang": ("Source Language", "Langue source", "Kaynak Dil"),
        "settings.targetLang": ("Target Language", "Langue cible", "Hedef Dil"),
        "settings.engine": ("Translation Engine", "Moteur de traduction", "Çeviri Motoru"),
        "settings.engineNote": ("Currently using Apple's native on-device engine. More local models may be added later.", "TransLens utilise le moteur de traduction intégré d’Apple sur cet appareil. D’autres modèles locaux pourront être ajoutés ultérieurement.", "Şu an Apple Native yerel çeviri motoru kullanılıyor. Gelecekte farklı yerel modeller eklenebilir."),
        "settings.prefs": ("Preferences", "Préférences", "Tercihler"),
        "settings.autoCopy": ("Auto Copy", "Copie automatique", "Otomatik Kopyala"),
        "settings.autoCopyNote": ("Automatically copies the result to the clipboard when translation finishes.", "Copie automatiquement la traduction dans le presse-papiers.", "Çeviri bittiğinde sonucu otomatik olarak panoya kopyalar."),
        "settings.system": ("System", "Système", "Sistem"),
        "settings.launchAtLogin": ("Launch at Login", "Ouvrir à l’ouverture de session", "Açılışta Başlat"),
        "settings.launchNote": ("TransLens runs automatically when macOS starts.", "TransLens s’ouvre automatiquement au démarrage de votre session.", "macOS başladığında TransLens otomatik olarak çalışır."),
        "settings.appearance": ("Appearance", "Apparence", "Görünüm"),
        "settings.darkMode": ("Dark Mode", "Mode sombre", "Koyu Mod"),
        "settings.darkModeNote": ("Leave off to use the system color.", "Désactivez cette option pour suivre l’apparence du système.", "Sistem rengini kullanmak için kapalı bırakın."),
        "settings.sound": ("Sound", "Son", "Ses"),
        "settings.soundEffects": ("Sound Effects", "Effets sonores", "Ses Efektleri"),
        "settings.soundNote": ("Plays an audible cue when translation completes.", "Émet un son à la fin de la traduction.", "Çeviri tamamlandığında sesli bildirim verir."),
        "settings.notifications": ("Notifications", "Notifications", "Bildirimler"),
        "settings.translationNotif": ("Translation Notification", "Notification de traduction", "Çeviri Bildirimi"),
        "settings.notifNote": ("Sends a notification when translation completes.", "Envoie une notification à la fin de la traduction.", "Çeviri tamamlandığında bildirim gönderir."),
        "about.description": ("TransLens is an AI-powered smart translation and OCR tool built for macOS.", "TransLens est un outil de traduction et de reconnaissance de texte pour macOS qui utilise l’intelligence artificielle.", "TransLens, macOS için geliştirilmiş yapay zeka destekli akıllı bir çeviri ve OCR aracıdır."),
        "about.developer": ("Developer:", "Développeur :", "Geliştirici:"),
        "about.copyright": ("© 2026 Baran Akter. Released under the MIT License.", "© 2026 Baran Akter. Publié sous licence MIT.", "© 2026 Baran Akter. MIT Lisansı ile yayımlanmıştır."),
        "language.auto": ("Detect automatically", "Détecter automatiquement", "Otomatik algıla"),
        "about.version": ("Version %@ (%@)", "Version %@ (%@)", "Sürüm %@ (%@)"),
        "common.close": ("Close", "Fermer", "Kapat"),
        "main.clear": ("Clear text", "Effacer le texte", "Metni temizle"),
        "main.expand": ("Expand window", "Agrandir la fenêtre", "Pencereyi genişlet"),
        "main.compact": ("Reduce window size", "Réduire la fenêtre", "Pencereyi küçült"),
        "main.offline": ("Offline", "Hors ligne", "Çevrimdışı"),
        "main.engine": ("Apple Translation", "Traduction Apple", "Apple Çeviri"),
        "main.duration": ("%.1f s", "%.1f s", "%.1f sn"),
        "command.selection": ("Translate Selection", "Traduire la sélection", "Seçili metni çevir"),
        "notification.complete": ("Translation complete", "Traduction terminée", "Çeviri tamamlandı"),
        "notification.error": ("Translation error", "Erreur de traduction", "Çeviri hatası"),
        "share.credit": ("Translated with TransLens", "Traduit avec TransLens", "TransLens ile çevrildi"),
        "health.network": ("No internet connection.", "Aucune connexion Internet.", "İnternet bağlantısı yok."),
        "health.accessibility": ("Accessibility permission is missing.", "L’autorisation d’accessibilité est requise.", "Erişilebilirlik izni gerekli."),
        "health.screen": ("Screen recording permission is missing.", "L’autorisation d’enregistrement de l’écran est requise.", "Ekran kaydı izni gerekli."),
    ]
}
