import Foundation
import AppKit
import Network
import Combine

@MainActor
class HealthCheckService: ObservableObject {
    static let shared = HealthCheckService()
    
    @Published var report = HealthReport(
        accessibility: .healthy,
        screenRecording: .healthy,
        network: .healthy,
        database: .healthy
    )
    
    private let monitor = NWPathMonitor()
    
    init() {
        startNetworkMonitoring()
    }
    
    func runFullCheck() {
        checkPermissions()
        checkNetwork()
    }
    
    private func checkPermissions() {
        let isAccGranted = AXIsProcessTrusted()
        report.accessibility = isAccGranted ? .healthy : .critical(LocalizationService.shared.translate("health.accessibility"))
        
        let isScrGranted = CGPreflightScreenCaptureAccess()
        report.screenRecording = isScrGranted ? .healthy : .critical(LocalizationService.shared.translate("health.screen"))
    }
    
    private func checkNetwork() {
        // Handled by monitor
    }
    
    private func startNetworkMonitoring() {
        monitor.pathUpdateHandler = { path in
            Task { @MainActor in
                self.report.network = (path.status == .satisfied) ? .healthy : .warning(LocalizationService.shared.translate("health.network"))
            }
        }
        let queue = DispatchQueue(label: "NetworkMonitor")
        monitor.start(queue: queue)
    }
    
    func openSystemSettings(for type: TLPermissionType) {
        let urlString: String
        switch type {
        case .accessibility:
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        case .screenRecording:
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        case .fullDiskAccess:
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_SystemPolicyAllFiles"
        }
        
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
}
