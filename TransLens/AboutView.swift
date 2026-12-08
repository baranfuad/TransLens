import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationService.shared

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.1))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
                .help(loc.translate("common.close"))
                .buttonStyle(.plain)
            }
            .padding([.top, .trailing])
            
            HStack(spacing: 12) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color(red: 0.2, green: 0.5, blue: 0.9))
                    .font(.system(size: 40))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("TransLens")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text(loc.format("about.version", UpdateService.shared.getCurrentVersion(), buildNumber))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Text(loc.translate("about.description"))
                .font(.system(size: 13))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Divider()
                .padding(.horizontal)
            
            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    Text(loc.translate("about.developer"))
                        .font(.system(size: 12, weight: .medium))
                    Text("Baran Akter")
                        .font(.system(size: 12))
                }
                
                Link(destination: URL(string: "mailto:baranfuad@gmail.com")!) {
                    Label("baranfuad@gmail.com", systemImage: "envelope.fill")
                        .font(.system(size: 12))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            
            Spacer(minLength: 10)
            
            Text(loc.translate("about.copyright"))
                .font(.system(size: 9))
                .foregroundColor(.secondary)
                .padding(.bottom, 12)
        }
        .frame(width: 350, height: 280)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
        .onAppear {
            if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "about_window" }) {
                window.level = .floating
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
}
