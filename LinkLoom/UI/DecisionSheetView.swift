import SwiftUI
import AppKit

struct DecisionSheetView: View {
    @EnvironmentObject private var coordinator: URLDispatchCoordinator
    let decision: URLDecision

    @State private var selectedBrowserID: String?
    @FocusState private var isBrowserListFocused: Bool
    
    private var hostText: String {
        decision.url.host() ?? decision.url.absoluteString
    }
    
    private var pathText: String {
        let p = decision.url.path(percentEncoded: false)
        return p.isEmpty ? "/" : p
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
        VStack(alignment: .leading, spacing: 14) {
            Text("Choose Browser")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(hostText)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(pathText)
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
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
                        HStack(spacing: 10) {
                            Image(nsImage: browser.icon)
                                .resizable()
                                .frame(width: 20, height: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(browser.name)
                                Text(browser.bundleIdentifier)
                                    .font(.system(size: 11, weight: .regular, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                        }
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
        .onChange(of: coordinator.availableBrowsers.map(\.id).joined(separator: ",")) { _ in
            applyDefaultSelectionIfNeeded()
            DispatchQueue.main.async {
                isBrowserListFocused = true
            }
        }
    }
}
