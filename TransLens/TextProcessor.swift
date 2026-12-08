import Foundation
import AppKit
import SwiftUI

final class TextProcessor: Sendable {
    static let shared = TextProcessor()
    
    private init() {}
    
    /// Çeviri için metni düzleştirir: editör satır kaydırmasından gelen TEK satır
    /// sonlarını boşluğa çevirir, paragraf ayıran ÇİFT satır sonlarını korur.
    /// (Seçili metin ve OCR sık sık cümle ortasında \n içerir; bu, Apple Translation'ın
    /// her satırı ayrı cümle sanıp çeviriyi bozmasına yol açar.)
    func normalizeForTranslation(_ text: String) -> String {
        var t = text.replacingOccurrences(of: "\r\n", with: "\n")
        t = t.replacingOccurrences(of: "\r", with: "\n")
        // 3+ ardışık satır sonunu 2'ye indir (paragraf)
        while t.contains("\n\n\n") { t = t.replacingOccurrences(of: "\n\n\n", with: "\n\n") }
        // Paragraf sınırlarını (çift \n) geçici olarak koru
        t = t.replacingOccurrences(of: "\n\n", with: "\u{2029}")
        // Tek satır sonu (kaydırma) -> boşluk
        t = t.replacingOccurrences(of: "\n", with: " ")
        // Paragrafları geri getir
        t = t.replacingOccurrences(of: "\u{2029}", with: "\n\n")
        // Fazla boşlukları tekle
        while t.contains("  ") { t = t.replacingOccurrences(of: "  ", with: " ") }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Teknik/kısayol sembollerini (⌘⌃⌥⇧ …) çeviri sırasında korur: Apple Translation
    /// bunları bozabiliyor (⌃⌘T -> ^£T). Private Use Area token'larıyla değiştirir —
    /// çeviri motoru anlamsız PUA'ya dokunmaz; restoreTechnicalSymbols geri koyar.
    /// Sembol yoksa no-op (map boş döner).
    private static let technicalSymbols = ["⌃", "⌘", "⌥", "⇧", "⏎", "⌫", "⎋", "⇪", "↩", "⌦"]

    func protectTechnicalSymbols(_ text: String) -> (text: String, map: [String: String]) {
        var result = text
        var map: [String: String] = [:]
        for (i, symbol) in TextProcessor.technicalSymbols.enumerated() where result.contains(symbol) {
            let token = "\u{E000}\(i)\u{E001}"
            result = result.replacingOccurrences(of: symbol, with: token)
            map[token] = symbol
        }
        return (result, map)
    }

    func restoreTechnicalSymbols(_ text: String, map: [String: String]) -> String {
        var result = text
        for (token, symbol) in map {
            result = result.replacingOccurrences(of: token, with: symbol)
        }
        return result
    }

    func normalizeText(_ text: String) -> String {
        var result = text
        result = result.replacingOccurrences(of: "\u{200B}", with: "")
        result = result.replacingOccurrences(of: "\u{200C}", with: "")
        result = result.replacingOccurrences(of: "\u{200D}", with: "")
        result = result.replacingOccurrences(of: "\u{FEFF}", with: "")
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        while result.contains("\n\n\n") {
            result = result.replacingOccurrences(of: "\n\n\n", with: "\n\n")
        }
        return result
    }
    
    func preserveSpecialCharacters(in text: String) -> String {
        let specialPatterns: [String] = [
            "\\{[^{}]+\\}",
            "\\[[^\\[\\]]+\\]",
            "<[^<>]+>",
            "```[\\s\\S]*?```",
            "`[^`]+`"
        ]
        var result = text
        for pattern in specialPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
                let range = NSRange(result.startIndex..., in: result)
                result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "<<<SPECIAL$0>>>")
            }
        }
        return result
    }
    
    func restoreSpecialCharacters(in text: String) -> String {
        return text.replacingOccurrences(of: "<<<SPECIAL", with: "")
            .replacingOccurrences(of: ">>>", with: "")
    }
    
    func extractCodeBlocks(from text: String) -> [(code: String, range: Range<String.Index>)] {
        var blocks: [(code: String, range: Range<String.Index>)] = []
        let pattern = "```[\\s\\S]*?```"
        
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let range = NSRange(text.startIndex..., in: text)
            let matches = regex.matches(in: text, options: [], range: range)
            
            for match in matches {
                if let swiftRange = Range(match.range, in: text) {
                    let code = String(text[swiftRange])
                    blocks.append((code: code, range: swiftRange))
                }
            }
        }
        return blocks
    }
    
    func preserveFormatting(_ text: String) -> String {
        var result = text
        result = preserveSpecialCharacters(in: result)
        let codeBlocks = extractCodeBlocks(from: result)
        for (index, block) in codeBlocks.enumerated() {
            result = result.replacingOccurrences(of: block.code, with: "<<<CODE_BLOCK_\(index)>>>")
        }
        return result
    }
    
    func restoreFormatting(_ text: String, original: String) -> String {
        var result = text
        let codeBlocks = extractCodeBlocks(from: original)
        for (index, block) in codeBlocks.enumerated() {
            result = result.replacingOccurrences(of: "<<<CODE_BLOCK_\(index)>>>", with: block.code)
        }
        return restoreSpecialCharacters(in: result)
    }
    
    func detectAndPreserveURLs(in text: String) -> (processed: String, urls: [(url: String, placeholder: String)]) {
        var result = text
        var urls: [(url: String, placeholder: String)] = []
        
        let urlPattern = "https?://[^\\s<>\\]\\)\"']+"
        if let regex = try? NSRegularExpression(pattern: urlPattern, options: []) {
            let range = NSRange(text.startIndex..., in: text)
            let matches = regex.matches(in: text, options: [], range: range).reversed()
            
            for (index, match) in matches.enumerated() {
                if let swiftRange = Range(match.range, in: text) {
                    let url = String(text[swiftRange])
                    let placeholder = "<<<URL_\(index)>>>"
                    result = result.replacingCharacters(in: swiftRange, with: placeholder)
                    urls.append((url: url, placeholder: placeholder))
                }
            }
        }
        return (processed: result, urls: urls)
    }
    
    func restoreURLs(in text: String, urls: [(url: String, placeholder: String)]) -> String {
        var result = text
        for item in urls {
            result = result.replacingOccurrences(of: item.placeholder, with: item.url)
        }
        return result
    }
    
    func extractURLs(from text: String) -> [String] {
        var urls: [String] = []
        let urlPattern = "https?://[^\\s<>\\]\\)\"']+"
        
        if let regex = try? NSRegularExpression(pattern: urlPattern, options: []) {
            let range = NSRange(text.startIndex..., in: text)
            let matches = regex.matches(in: text, options: [], range: range)
            
            for match in matches {
                if let swiftRange = Range(match.range, in: text) {
                    urls.append(String(text[swiftRange]))
                }
            }
        }
        return urls
    }
    
    static let rtlLanguages: Set<String> = ["ar", "he", "fa", "ur", "yi", "ps", "sd"]
    
    func isRTL(language: String) -> Bool {
        return TextProcessor.rtlLanguages.contains(language)
    }
    
    func detectLanguageDirection(_ text: String) -> LayoutDirection {
        let rtlRanges: [String] = ["\\p{Arabic}", "\\p{Hebrew}", "\\p{Hebrew}"]
        
        for range in rtlRanges {
            if let regex = try? NSRegularExpression(pattern: range, options: []) {
                let range = NSRange(text.startIndex..., in: text)
                if regex.firstMatch(in: text, options: [], range: range) != nil {
                    return .rightToLeft
                }
            }
        }
        return .leftToRight
    }
}