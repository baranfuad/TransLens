import XCTest
@testable import TransLens

@MainActor
final class LocalizationServiceTests: XCTestCase {
    
    func testLanguageDisplayName() {
        // Native adlar (romanize 'Turkce' vb. düzeltildi)
        XCTAssertEqual(Language.english.displayName, "English")
        XCTAssertEqual(Language.turkish.displayName, "Türkçe")
        XCTAssertEqual(Language.german.displayName, "Deutsch")
        XCTAssertEqual(Language.french.displayName, "Français")
    }

    func testLanguageFlag() {
        // en/de/fr/es/it/pt hepsi 🇪🇺 idi -> her dile doğru bayrak
        XCTAssertEqual(Language.turkish.flag, "🇹🇷")
        XCTAssertEqual(Language.english.flag, "🇬🇧")
        XCTAssertEqual(Language.german.flag, "🇩🇪")
        XCTAssertNotEqual(Language.english.flag, Language.german.flag)
    }

    func testRTL() {
        XCTAssertTrue(Language.arabic.isRTL)
        XCTAssertFalse(Language.english.isRTL)
    }

    func testAllLanguages() {
        XCTAssertEqual(Language.allCases.count, 13)
    }

    func testTranslateFallsBackToKey() {
        // Bilinmeyen anahtar -> anahtarın kendisi (in-code tablo fallback'i)
        XCTAssertEqual(LocalizationService.shared.translate("nonexistent.key.xyz"), "nonexistent.key.xyz")
    }

    func testTranslateKnownKey() {
        // Bilinen anahtar boş dönmemeli (EN veya TR tablodan)
        XCTAssertFalse(LocalizationService.shared.translate("menu.settings").isEmpty)
    }

    func testFreshInstallAndLanguageChanges() throws {
        let suiteName = "TransLensTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        for systemLanguage in ["tr", "fr"] {
            defaults.set([systemLanguage], forKey: "AppleLanguages")
            XCTAssertEqual(LocalizationService(userDefaults: defaults).currentLanguage, .english)
        }
        let loc = LocalizationService(userDefaults: defaults)
        XCTAssertEqual(LocalizationService.interfaceLanguages, [.english, .french, .turkish])
        for (language, title) in [(Language.french, "Réglages"), (.turkish, "Ayarlar"), (.english, "Settings")] {
            loc.setLanguage(language)
            XCTAssertEqual(loc.translate("settings.title"), title)
            XCTAssertEqual(LocalizationService(userDefaults: defaults).currentLanguage, language)
        }
        defaults.set("auto", forKey: "translens_ui_language")
        XCTAssertEqual(LocalizationService(userDefaults: defaults).currentLanguage, .english)
    }

    func testCatalogFormatsAndParentheses() {
        for (key, entry) in LocalizationService.strings {
            func tokens(_ text: String) -> [String] {
                text.matches(of: try! Regex("%(?:[.][0-9]+)?[@df]|[()]")).map { String(text[$0.range]) }
            }
            XCTAssertFalse(entry.fr.isEmpty || entry.tr.isEmpty || entry.en.isEmpty, key)
            XCTAssertEqual(tokens(entry.en), tokens(entry.fr), key)
            XCTAssertEqual(tokens(entry.en), tokens(entry.tr), key)
        }
    }

    func testTranslationRequestUsesIndependentSnapshot() {
        XCTAssertEqual(Array(Language.allCases.prefix(4)), [.auto, .english, .turkish, .french])
        let initial = TranslationRequest(text: "Bonjour", settings: nil)
        XCTAssertNil(initial.configuration.source)
        XCTAssertEqual(initial.configuration.target?.languageCode?.identifier, "en")
        let settings = AppSettings(defaultSourceLang: "fr", defaultTargetLang: "tr")
        let request = TranslationRequest(text: "Bonjour", settings: settings)
        settings.defaultSourceLang = "auto"
        settings.defaultTargetLang = "en"
        XCTAssertEqual(request.configuration.source?.languageCode?.identifier, "fr")
        XCTAssertEqual(request.configuration.target?.languageCode?.identifier, "tr")
        XCTAssertEqual(request.source.rawValue, "fr")
        XCTAssertEqual(request.target.rawValue, "tr")
        XCTAssertEqual(request.text, "Bonjour")
    }
}
