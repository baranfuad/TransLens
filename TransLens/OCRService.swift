import Foundation
import Vision
import AppKit

struct OCRService {
    static let shared = OCRService()

    /// Görüntüdeki metni tanır. Vision işi arka planda (detached) yapılır; sonuç
    /// `await` ile döner — çağıran MainActor'da güvenle kullanır. Callback API yok:
    /// `perform` senkron döndüğünde `request.results` hazırdır, doğrudan okunur.
    @MainActor
    func performOCR(on image: NSImage) async -> String? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }

        return await Task.detached {
            let requestHandler = VNImageRequestHandler(cgImage: cgImage)
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate

            do {
                try requestHandler.perform([request])
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    return nil
                }
                let recognizedStrings = observations.compactMap {
                    $0.topCandidates(1).first?.string
                }
                return recognizedStrings.joined(separator: "\n")
            } catch {
                Log.ocr.error("Unable to perform OCR: \(error)")
                return nil
            }
        }.value
    }
}
