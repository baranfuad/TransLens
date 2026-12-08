import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var isPresented: Bool
    @State private var currentStep = 0
    @State private var refreshKey = 0
    @Query private var settings: [AppSettings]
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var permissionService = PermissionService.shared
    @ObservedObject private var loc = LocalizationService.shared

    init(isPresented: Binding<Bool>) {
        self._isPresented = isPresented
    }

    var steps: [OnboardingStep] {
        [
            OnboardingStep(title: loc.translate("onboarding.welcome.title"), description: loc.translate("onboarding.welcome.desc"), icon: "character.bubble.fill"),
            OnboardingStep(title: loc.translate("onboarding.accessibility.title"), description: loc.translate("onboarding.accessibility.desc"), icon: "accessibility", permissionType: .accessibility),
            OnboardingStep(title: loc.translate("onboarding.screen.title"), description: loc.translate("onboarding.screen.desc"), icon: "camera.viewfinder", permissionType: .screenRecording)
        ]
    }
    
    var body: some View {
        VStack(spacing: 30) {
            HStack {
                Spacer()
                Button(action: { dismissOnboarding() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .help(loc.translate("common.close"))
                .buttonStyle(.plain)
            }
            
            Image(systemName: steps[currentStep].icon)
                .font(.system(size: 60))
                .foregroundColor(.indigo)
                .symbolEffect(.bounce, value: currentStep)
                .id(refreshKey)
            
            VStack(spacing: 10) {
                Text(steps[currentStep].title)
                    .font(.title.bold())
                Text(steps[currentStep].description)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            }
            
            if let type = steps[currentStep].permissionType {
                PermissionStatusView(type: type, isGranted: isGranted(type: type)) {
                    requestPermission(type: type)
                }
            }
            
            // Tüm izinler verildiğinde hazır mesajı (otomatik relaunch YOK).
            if permissionService.isAccessibilityGranted && permissionService.isScreenRecordingGranted {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.green)
                    Text(loc.translate("onboarding.allDone.title"))
                        .font(.headline)
                        .foregroundColor(.green)
                    Text(loc.translate("onboarding.allDone.desc"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
            
            Spacer()
            
            HStack {
                if currentStep > 0 {
                    Button(loc.translate("onboarding.back")) { currentStep -= 1 }
                }
                Spacer()
                Button(currentStep == steps.count - 1 ? loc.translate("onboarding.start") : loc.translate("onboarding.next")) {
                    if currentStep < steps.count - 1 {
                        currentStep += 1
                    } else {
                        finishOnboarding()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(steps[currentStep].permissionType != nil && !isGranted(type: steps[currentStep].permissionType!))
            }
        }
        .padding(40)
        .frame(width: 450, height: 500)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
        .onChange(of: permissionService.isAccessibilityGranted) { refreshKey += 1 }
        .onChange(of: permissionService.isScreenRecordingGranted) { refreshKey += 1 }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Kullanıcı Ayarlar'da izni verip TransLens'e döndüğünde durumu tazele
            // (PermissionService timer'sız; refresh aktif-döngüde tetiklenir).
            permissionService.refresh()
        }
    }
    
    private func finishOnboarding() {
        if let currentSettings = settings.first {
            currentSettings.isOnboardingComplete = true
        } else {
            let newSettings = AppSettings()
            newSettings.isOnboardingComplete = true
            modelContext.insert(newSettings)
        }
        
        // Close the onboarding window
        isPresented = false
        
        // Close the window via NSWindow
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "onboarding_window" }) {
            window.close()
        }
    }
    
    private func dismissOnboarding() {
        isPresented = false
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "onboarding_window" }) {
            window.close()
        }
    }
    
    private func isGranted(type: TLPermissionType) -> Bool {
        switch type {
        case .accessibility: return permissionService.isAccessibilityGranted
        case .screenRecording: return permissionService.isScreenRecordingGranted
        case .fullDiskAccess: return hasFullDiskAccess()
        }
    }
    
    private func hasFullDiskAccess() -> Bool {
        let testPath = NSHomeDirectory() + "/Library/Application Support/com.apple.TCC/TCC.db"
        return FileManager.default.isWritableFile(atPath: testPath)
    }
    
    private func requestPermission(type: TLPermissionType) {
        switch type {
        case .accessibility: permissionService.requestAccessibility()
        case .screenRecording: permissionService.requestScreenRecording()
        case .fullDiskAccess:
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_SystemPolicyAllFiles") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

struct OnboardingStep {
    let title: String
    let description: String
    let icon: String
    var permissionType: TLPermissionType? = nil
}

struct PermissionStatusView: View {
    let type: TLPermissionType
    let isGranted: Bool
    let action: () -> Void
    @ObservedObject private var loc = LocalizationService.shared

    var body: some View {
        HStack {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundColor(isGranted ? .green : .orange)
            Text(isGranted ? loc.translate("onboarding.granted") : loc.translate("onboarding.required"))
                .font(.subheadline)
            Spacer()
            if !isGranted {
                Button(loc.translate("onboarding.grant"), action: action)
                    .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.primary.opacity(0.05))
        .cornerRadius(12)
    }
}
