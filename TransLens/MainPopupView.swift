import SwiftUI
import SwiftData
@preconcurrency import Translation

struct MainPopupView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openWindow) private var openWindow
    @Query private var settings: [AppSettings]
    @ObservedObject private var healthService = HealthCheckService.shared
    @ObservedObject private var router = PopupRouter.shared
    @ObservedObject private var loc = LocalizationService.shared

    @State private var inputText: String = ""
    @State private var translatedText: String = ""
    @State private var isTranslating: Bool = false
    @State private var isCapturing: Bool = false
    @State private var activeApp: String = "macOS"
    @State private var errorMessage: String = ""
    @State private var errorTimer: Timer?
    
    @State private var pendingRequest: TranslationRequest?
    @State private var translationConfig: TranslationSession.Configuration?
    
    @State private var isMaximized: Bool = false
    @State private var saveTimer: Timer?
    @State private var characterCount: Int = 0
    @State private var isOverLimit: Bool = false
    @State private var previousInput: String = ""
    @State private var previousTranslated: String = ""
    // Undo hedefi = bir önceki BAŞARILI çeviri çifti. lastCommitted, çeviri
    // tamamlandığında (input+output kesinleşince) güncellenir — böylece undo
    // hem kaynağı hem çeviriyi birlikte geri alır.
    @State private var lastCommittedInput: String = ""
    @State private var lastCommittedOutput: String = ""
    @State private var translationStartTime: Date?
    @State private var lastTranslationDuration: Double = 0
    @State private var currentHistoryItem: HistoryItem?
    
    private let maxCharacters = 5000
    
    var body: some View {
        VStack(spacing: 0) {
            // Custom Header
            CustomHeader(
                title: "TransLens",
                isMaximized: isMaximized,
                onOCR: startOCR,
                onToggleSize: toggleSize,
                openSettings: openSettings,
                onClose: {
                    if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "translation_window" }) {
                        window.orderOut(nil)
                    }
                }
            )
            .padding(.top, 12) // Add some padding to avoid being too close to the top
            
            VStack(spacing: 8) {
                if isMaximized {
                    // Side-by-Side Layout
                    HStack(spacing: 16) {
                        // Input Area
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label(loc.translate("main.sourceText"), systemImage: "text.quote")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Spacer()
                                if !inputText.isEmpty {
                                    Text("\(characterCount)/\(maxCharacters)")
                                        .font(.system(size: 10, weight: isOverLimit ? .bold : .regular))
                                        .foregroundColor(isOverLimit ? .red : .secondary)
                                    Button(action: { withAnimation { inputText = "" } }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                    .help(loc.translate("main.clear"))
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            ZStack(alignment: .bottomTrailing) {
                                TextEditor(text: $inputText)
                                    .font(.system(size: 14))
                                    .padding(12)
                                    .frame(maxHeight: .infinity)
                                    .scrollContentBackground(.hidden)
                                    .background(Color.black.opacity(0.05))
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                                    )
                            }
                        }
                        
                        // Translation Result Area
                        VStack(alignment: .leading, spacing: 8) {
                            Label(loc.translate("main.result"), systemImage: "character.book.closed.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.indigo)
                            
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(LinearGradient(colors: [.indigo.opacity(0.15), .blue.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.indigo.opacity(0.3), lineWidth: 1)
                                    )
                                
                                if isTranslating {
                                    ProgressView()
                                } else if !translatedText.isEmpty {
                                    ScrollView {
                                        Text(translatedText)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.primary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(12)
                                    }
                                } else {
                                    Text(loc.translate("main.placeholderShort"))
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                        .italic()
                                }
                            }
                            .frame(maxHeight: .infinity)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(maxHeight: .infinity)
                } else {
                    // Standard Vertical Layout
                    VStack(spacing: 12) {
                        // Input Area
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label(loc.translate("main.sourceText"), systemImage: "text.quote")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Spacer()
                                if !inputText.isEmpty {
                                    Text("\(characterCount)/\(maxCharacters)")
                                        .font(.system(size: 10, weight: isOverLimit ? .bold : .regular))
                                        .foregroundColor(isOverLimit ? .red : .secondary)
                                    Button(action: { withAnimation { inputText = "" } }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                    .help(loc.translate("main.clear"))
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            ZStack(alignment: .bottomTrailing) {
                                TextEditor(text: $inputText)
                                    .font(.system(size: 14))
                                    .padding(12)
                                    .frame(height: 140)
                                    .scrollContentBackground(.hidden)
                                    .background(Color.black.opacity(0.05))
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                                    )
                                    .onDrop(of: [.text], isTargeted: nil) { providers in
                                        for provider in providers {
                                            _ = provider.loadObject(ofClass: String.self) { text, _ in
                                                if let text = text {
                                                    DispatchQueue.main.async {
                                                        self.inputText = text
                                                    }
                                                }
                                            }
                                        }
                                        return true
                                    }
                            }
                        }
                        
                        // Translation Result Area (Output)
                        VStack(alignment: .leading, spacing: 8) {
                            Label(loc.translate("main.result"), systemImage: "character.book.closed.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.indigo)
                            
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(LinearGradient(colors: [.indigo.opacity(0.15), .blue.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.indigo.opacity(0.3), lineWidth: 1)
                                    )
                                
                                if isTranslating {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else if !translatedText.isEmpty {
                                    ScrollView {
                                        Text(translatedText)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.primary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(12)
                                    }
                                } else {
                                    Text(loc.translate("main.placeholder"))
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                        .italic()
                                }
                            }
                            .frame(height: 140)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                
                // Magic Translate Button
                Button(action: performTranslation) {
                    HStack {
                        Image(systemName: "sparkles")
                        Text(loc.translate("main.translate"))
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: isMaximized ? 300 : .infinity)
                    .padding(.vertical, 12)
                    .background(LinearGradient(colors: [.indigo, .blue], startPoint: .leading, endPoint: .trailing))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .shadow(color: .blue.opacity(0.3), radius: 5, y: 2)
                }
                .buttonStyle(.plain)
                .disabled(inputText.isEmpty || isTranslating)
                .opacity(inputText.isEmpty ? 0.6 : 1.0)
                .padding(.horizontal, isMaximized ? 0 : 16)
                
                // Error Message
                if !errorMessage.isEmpty {
                    Text(errorMessage == "error.charLimit" ? loc.format(errorMessage, maxCharacters) : loc.translate(errorMessage))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.8))
                        .cornerRadius(20)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                
                // Action Grid
                if !translatedText.isEmpty {
                    HStack(spacing: 12) {
                        // Undo artık gerçekten bağlı: butona + doğru keyboardShortcut'a (Cmd+Z).
                        // Eskiden .keyboardShortcut view köküne bağlıydı -> hiç tetiklenmiyordu.
                        ActionButton(icon: "arrow.uturn.backward", label: loc.translate("main.undo")) { undoLastTranslation() }
                            .keyboardShortcut("z", modifiers: .command)
                        ActionButton(icon: "doc.on.doc", label: loc.translate("main.copy")) { copyToClipboard() }
                        ActionButton(icon: "square.and.arrow.up", label: loc.translate("main.share")) { shareTranslation() }
                        ActionButton(icon: "arrow.left.arrow.right", label: loc.translate("main.compare")) { compareTranslation() }
                        ActionButton(icon: "star", label: loc.translate("main.favorite")) { toggleFavorite() }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, isMaximized ? 16 : 0)
                }
            }
            .padding(.vertical, 8)
            
            // Footer
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "cpu")
                        .font(.system(size: 10))
                    Text(loc.translate(isOfflineMode ? "main.offline" : "main.engine"))
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundColor(isOfflineMode ? .orange : .secondary)
                
                Spacer()
                
                if lastTranslationDuration > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 9))
                        Text(loc.format("main.duration", lastTranslationDuration))
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(.secondary)
                    
                    Spacer()
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "app.badge")
                        .font(.system(size: 9))
                    Text(activeApp)
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.03))
        }
        .frame(width: isMaximized ? 1000 : 400, height: isMaximized ? 650 : 580)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isMaximized)
        .onAppear {
            activeApp = AccessibilityService.shared.getActiveAppName()
            WindowPresenter.bringToFront(id: "translation_window", level: .mainMenu + 1)
            loadSavedDraft()
        }
        .translationTask(translationConfig) { [pendingRequest] session in
            guard let request = pendingRequest else { return }
            let normalized = TextProcessor.shared.normalizeForTranslation(request.text)
            guard !normalized.isEmpty else { return }
            // Teknik sembolleri (⌘⌃…) koru — Apple Translation bozuyor.
            let (protected, symbolMap) = TextProcessor.shared.protectTechnicalSymbols(normalized)
            Log.translation.debug("Starting translation: \(protected.prefix(30))")
            do {
                let response = try await session.translate(protected)
                let restored = TextProcessor.shared.restoreTechnicalSymbols(response.targetText, map: symbolMap)
                guard !Task.isCancelled, self.pendingRequest?.id == request.id else { return }
                handleTranslationResult(restored, request: request)
            } catch {
                Log.translation.error("Translation error: \(error)")
                guard !Task.isCancelled, self.pendingRequest?.id == request.id else { return }
                switch error {
                case TranslationError.unsupportedSourceLanguage: showError("error.sourceUnsupported")
                case TranslationError.unsupportedTargetLanguage: showError("error.targetUnsupported")
                case TranslationError.unsupportedLanguagePairing: showError("error.pairUnsupported")
                case TranslationError.unableToIdentifyLanguage: showError("error.identify")
                case TranslationError.nothingToTranslate: showError("error.empty")
                default: showError("error.translateFailed")
                }
                isTranslating = false
            }
        }
        .onChange(of: inputText) { _, newValue in
            characterCount = newValue.count
            isOverLimit = characterCount > maxCharacters
            scheduleAutoSave()
        }
        .onChange(of: translatedText) { _, newValue in
            scheduleAutoSave()
        }
        .onReceive(router.$pending.compactMap { $0 }) { intent in
            consume(intent)
            router.pending = nil
        }
    }

    /// Router niyetini uygular. Tek giriş noktası: hotkey, menü ve komut hepsi buradan geçer.
    private func consume(_ intent: PopupIntent) {
        switch intent {
        case .fill(let text):
            inputText = text
            performTranslation()
        case .translateSelection(let text):
            autoExtractAndTranslate(passedText: text)
        case .ocr:
            startOCR()
        }
    }
    
    private func performTranslation() {
        guard !TextProcessor.shared.normalizeForTranslation(inputText).isEmpty else { return }
        if inputText.count > maxCharacters {
            showError("error.charLimit")
            return
        }
        Log.translation.debug("Starting translation: \(inputText.prefix(30))")
        withAnimation { isTranslating = true }
        translationStartTime = Date()
        
        let request = TranslationRequest(text: inputText, settings: settings.first)
        pendingRequest = request
        let configuration = request.configuration
        if translationConfig?.source == configuration.source && translationConfig?.target == configuration.target {
            translationConfig?.invalidate()
        } else {
            translationConfig = configuration
        }
    }

    private func handleTranslationResult(_ result: String, request: TranslationRequest) {
        if let startTime = translationStartTime {
            lastTranslationDuration = Date().timeIntervalSince(startTime)
        }
        withAnimation {
            translatedText = result
            errorMessage = ""
            isTranslating = false
        }
        playCompletionSound()
        previousInput = lastCommittedInput
        previousTranslated = lastCommittedOutput
        lastCommittedInput = request.text
        lastCommittedOutput = result

        if let existing = HistoryManager.shared.findDuplicate(context: modelContext, sourceText: request.text,
                                                              sourceLang: request.source.rawValue, targetLang: request.target.rawValue) {
            existing.translatedText = result
            existing.timestamp = Date()
            currentHistoryItem = existing
        } else {
            let item = HistoryItem(sourceText: request.text, translatedText: result,
                                   sourceLang: request.source.rawValue, targetLang: request.target.rawValue)
            modelContext.insert(item)
            currentHistoryItem = item
        }
        HistoryManager.shared.enforceLimit(context: modelContext)
        if settings.first?.autoCopy == true { copyToClipboard() }
    }

    private func showError(_ message: String) {
        self.errorMessage = message
        self.errorTimer?.invalidate()
        self.errorTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { _ in
            DispatchQueue.main.async {
                withAnimation {
                    self.errorMessage = ""
                }
            }
        }
    }
    
    private func startOCR() {
        isCapturing = true
        ScreenCaptureService.shared.captureScreenArea { data in
            Task { @MainActor in
                self.isCapturing = false
                guard let data, let image = NSImage(data: data) else {
                    self.showError("error.captureFailed")
                    return
                }
                let text = await OCRService.shared.performOCR(on: image)
                guard let text, !text.isEmpty else {
                    self.showError("error.ocrFailed")
                    return
                }
                withAnimation {
                    // ⌃⌘T ile tutarlı: OCR metnini de normalize et (satır kaydırmalarını
                    // birleştir), yoksa 'without\nexposing' gibi kırılmalar çeviriye taşınır.
                    self.inputText = TextProcessor.shared.normalizeForTranslation(text)
                    self.performTranslation()
                    self.triggerHaptic(.generic)
                }
            }
        }
    }
    
    private func copyToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(translatedText, forType: .string)
        triggerHaptic(.generic)
    }
    
    private func shareTranslation() {
        let formattedText = ShareService.shared.copyWithFormat(source: inputText, translated: translatedText)
        
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "translation_window" }),
           let contentView = window.contentView {
            ShareService.shared.share(text: formattedText, from: contentView)
            triggerHaptic(.generic)
        }
    }
    
    private func compareTranslation() {
        let comparison = ShareService.shared.copyWithFormat(source: inputText, translated: translatedText)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(comparison, forType: .string)
        triggerHaptic(.generic)
    }
    
    private func triggerHaptic(_ type: NSHapticFeedbackManager.FeedbackPattern) {
        NSHapticFeedbackManager.defaultPerformer.perform(type, performanceTime: .now)
    }
    
    private func playCompletionSound() {
        guard settings.first?.soundEnabled == true else { return }
        NSSound(named: .init("Pop"))?.play()
    }
    
    
    private var isOfflineMode: Bool {
        if case .healthy = healthService.report.network {
            return false
        }
        return true
    }
    
    private func toggleFavorite() {
        if let item = currentHistoryItem {
            item.isFavorite.toggle()
            triggerHaptic(.generic)
        }
    }
    
    func autoExtractAndTranslate(passedText: String? = nil) {
        // Clear previous state
        withAnimation {
            self.inputText = ""
            self.translatedText = ""
        }
        
        // handleHotkey metni zaten kaynak uygulama öndeyken aldı; burada tekrar
        // getSelectedText çağırmak (TransLens öndeyken) yanlış metin verir.
        let textToTranslate = passedText

        if let selectedText = textToTranslate, !selectedText.isEmpty {
            withAnimation {
                self.inputText = TextProcessor.shared.normalizeForTranslation(selectedText)
                self.performTranslation()
                triggerHaptic(.generic)
            }
        } else {
            Log.translation.debug("No text selected or extraction failed")
            showError("error.noSelection")
            triggerHaptic(.generic)
        }
    }
    private func openSettings() {
        openWindow(id: "custom_settings_window")
        WindowPresenter.bringToFront(id: "custom_settings_window", level: .floating)
    }
    
    private func toggleSize() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            isMaximized.toggle()
        }
        
        // Adjust window position if needed
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "translation_window" }) {
            let currentFrame = window.frame
            let newWidth: CGFloat = isMaximized ? 1000 : 400
            let newHeight: CGFloat = isMaximized ? 650 : 580
            
            let newFrame = NSRect(
                x: currentFrame.origin.x - (newWidth - currentFrame.width) / 2,
                y: currentFrame.origin.y - (newHeight - currentFrame.height) / 2,
                width: newWidth,
                height: newHeight
            )
            
            window.setFrame(newFrame, display: true, animate: true)
        }
        
        triggerHaptic(.generic)
    }
    
    private func scheduleAutoSave() {
        saveTimer?.invalidate()
        saveTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { _ in
            DispatchQueue.main.async {
                DraftService.shared.saveDraft(input: self.inputText, output: self.translatedText)
            }
        }
    }
    
    private func loadSavedDraft() {
        // Metin zaten varsa (hotkey ile geldi) eski taslağı YÜKLEME — üzerine yazma.
        guard inputText.isEmpty else { return }
        let draft = DraftService.shared.loadDraft()
        if draft.timestamp != nil && !draft.input.isEmpty {
            inputText = draft.input
            if !draft.output.isEmpty {
                translatedText = draft.output
            }
        }
    }
    
    private func undoLastTranslation() {
        withAnimation {
            // Kaynak + çeviri birlikte swap edilir.
            let tempInput = inputText
            let tempTranslated = translatedText
            inputText = previousInput
            translatedText = previousTranslated
            previousInput = tempInput
            previousTranslated = tempTranslated
        }
        // lastCommitted'ı görünen çiftle eşitle -> tekrar bas (redo) tutarlı çalışır.
        lastCommittedInput = inputText
        lastCommittedOutput = translatedText
        triggerHaptic(.generic)
    }
}

struct ActionButton: View {
    let icon: String
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(label)
                    .font(.system(size: 9, weight: .bold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.05))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

struct CustomHeader: View {
    @ObservedObject private var loc = LocalizationService.shared
    @ObservedObject private var healthService = HealthCheckService.shared
    let title: String
    let isMaximized: Bool
    var onOCR: () -> Void
    var onToggleSize: () -> Void
    var openSettings: () -> Void
    var onClose: () -> Void
    
    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color(red: 0.2, green: 0.5, blue: 0.9))
                    .font(.system(size: 18, weight: .bold))
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .padding(.leading, 16)
            
            Spacer()
            
            HStack(spacing: 12) {
                // Online Status
                HStack(spacing: 4) {
                    Circle()
                        .fill(healthService.report.network == .healthy ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.primary.opacity(0.05))
                .cornerRadius(20)

                Button(action: onOCR) { 
                    Image(systemName: "camera.viewfinder") 
                        .font(.system(size: 14, weight: .medium))
                }
                .help(loc.translate("menu.capture"))
                
                Button(action: onToggleSize) {
                    Image(systemName: isMaximized ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(red: 0.2, green: 0.5, blue: 0.9))
                }
                .help(loc.translate(isMaximized ? "main.compact" : "main.expand"))
                
                Button(action: openSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14))
                }
                .help(loc.translate("settings.title"))
                
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.1))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
                .help(loc.translate("common.close"))
                .padding(.trailing, 16)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
        .frame(height: 44)
        .background(Color.primary.opacity(0.03))
        .border(SeparatorShapeStyle(), which: .bottom)
    }
}

extension View {
    func border(_ content: some ShapeStyle, which edge: Edge) -> some View {
        overlay(
            Rectangle()
                .fill(content)
                .frame(height: edge == .top || edge == .bottom ? 1 : nil)
                .frame(width: edge == .leading || edge == .trailing ? 1 : nil),
            alignment: Alignment(horizontal: .center, vertical: edge == .top ? .top : (edge == .bottom ? .bottom : .center))
        )
    }
}
