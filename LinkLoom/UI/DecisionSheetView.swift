import SwiftUI
import AppKit

struct DecisionSheetView: View {
    @EnvironmentObject private var coordinator: URLDispatchCoordinator
    let decision: URLDecision

    @State private var selectedBrowserID: String?
    @FocusState private var isBrowserListFocused: Bool
    
    private var fullURLText: String {
        decision.url.absoluteString
    }

    private var hostLabelText: String {
        decision.url.host() ?? "Web Link"
    }

    private var schemeLabelText: String {
        (decision.url.scheme ?? "web").uppercased()
    }
    
    private var selectedBrowser: BrowserApp? {
        guard let id = selectedBrowserID else { return nil }
        return coordinator.availableBrowsers.first(where: { $0.id == id })
    }

    private func applyDefaultSelectionIfNeeded() {
        guard !coordinator.availableBrowsers.isEmpty else {
            selectedBrowserID = nil
            return
        }
        if let selectedBrowserID,
           coordinator.availableBrowsers.contains(where: { $0.id == selectedBrowserID }) {
            return
        }
        selectedBrowserID = coordinator.availableBrowsers.first?.id
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose Browser")
                .font(.system(size: 22, weight: .semibold, design: .rounded))

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(schemeLabelText)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.primary.opacity(0.08), in: Capsule())

                    Text(hostLabelText)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Text(fullURLText)
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }
            .padding(12)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            
            if let message = coordinator.lastErrorMessage {
                Text(message)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.red)
            }
            
            if coordinator.availableBrowsers.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Button("Refresh") {
                        coordinator.retryBrowserScan()
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            } else {
                List(selection: $selectedBrowserID) {
                    ForEach(coordinator.availableBrowsers) { browser in
                        HStack(spacing: 12) {
                            Image(nsImage: browser.icon)
                                .resizable()
                                .interpolation(.high)
                                .frame(width: 22, height: 22)
                                .padding(6)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(browser.name)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                Text(browser.bundleIdentifier)
                                    .font(.system(size: 11, weight: .regular, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 2)
                        .tag(browser.id)
                    }
                }
                .focused($isBrowserListFocused)
                .frame(height: 220)
            }
            
            HStack {
                Button("Cancel") {
                    coordinator.cancel(decision: decision)
                }
                .keyboardShortcut(.cancelAction)
                
                Spacer()
                
                Button("Open") {
                    guard let browser = selectedBrowser else { return }
                    coordinator.choose(browser: browser, for: decision)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedBrowser == nil)
            }
        }
        .padding(18)
        .frame(width: 560)
        .onAppear {
            coordinator.refreshBrowsersIfNeeded()
            applyDefaultSelectionIfNeeded()
            DispatchQueue.main.async {
                isBrowserListFocused = true
            }
        }
        .onChange(of: coordinator.availableBrowsers.map { $0.id }.joined(separator: ",")) { _ in
            applyDefaultSelectionIfNeeded()
            DispatchQueue.main.async {
                isBrowserListFocused = true
            }
        }
    }
}
