import Foundation
import AppKit

@MainActor
class ScreenCaptureService {
    static let shared = ScreenCaptureService()

    func captureScreenArea(completion: @escaping @Sendable (NSImage?) -> Void) {
        // Geçici DOSYAYA yakala (-c/clipboard DEĞİL) — kullanıcının panosuna hiç
        // dokunmaz (K-06 pano ezme sorunu). -i: interaktif seçim, -x: sessiz.
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("translens_capture_\(UUID().uuidString).png")

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        task.arguments = ["-i", "-x", tempURL.path]

        task.terminationHandler = { _ in
            DispatchQueue.main.async {
                defer { try? FileManager.default.removeItem(at: tempURL) }
                // Kullanıcı iptal ederse (ESC) dosya oluşmaz -> nil.
                guard let data = try? Data(contentsOf: tempURL),
                      let image = NSImage(data: data) else {
                    completion(nil)
                    return
                }
                completion(image)
            }
        }

        do {
            try task.run()
        } catch {
            Log.ocr.error("screencapture launch failed: \(error)")
            completion(nil)
        }
    }
}
