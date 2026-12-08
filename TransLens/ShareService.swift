import Foundation
import AppKit

@MainActor
final class ShareService {
    static let shared = ShareService()
    
    private init() {}
    
    func share(text: String, from view: NSView, completion: ((Bool) -> Void)? = nil) {
        let picker = NSSharingServicePicker(items: [text])
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        completion?(true)
    }
    
    func shareMultiple(items: [Any], from view: NSView) {
        let picker = NSSharingServicePicker(items: items)
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
    }
    
    func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
    
    func copyWithFormat(source: String, translated: String) -> String {
        return """
        \(LocalizationService.shared.translate("menu.source")):
        \(source)
        
        \(LocalizationService.shared.translate("menu.translation")):
        \(translated)
        
        ---
        \(LocalizationService.shared.translate("share.credit"))
        """
    }
}