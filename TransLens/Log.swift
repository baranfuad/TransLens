import os

/// Tek log yolu (print yerine). `os.Logger` unified logging'e yazar:
/// DEBUG'da Xcode/Console'da görünür, RELEASE'de stdout'u kirletmez ve string
/// interpolation'ı varsayılan olarak gizler (privacy). Kategoriye göre süzülebilir.
enum Log {
    private static let subsystem = "com.baranfuad.translens"
    static let app = Logger(subsystem: subsystem, category: "app")
    static let translation = Logger(subsystem: subsystem, category: "translation")
    static let ocr = Logger(subsystem: subsystem, category: "ocr")
}
