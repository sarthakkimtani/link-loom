import Foundation
import AppKit
import SwiftUI

@MainActor
final class URLDispatchCoordinator: NSObject, ObservableObject, NSWindowDelegate {
    static let shared = URLDispatchCoordinator()

    @Published var activeDecision: URLDecision?
    @Published private(set) var availableBrowsers: [BrowserApp] = []
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var isDefaultBrowser = false

    private var queue: [URL] = []
    private let discoveryService: BrowserDiscoveryProviding
    private let launcher: BrowserLaunching
    private let defaultBrowserService: DefaultBrowserManaging
    private var isRefreshingBrowsers = false
    private var ownBundleIdentifier: String?
    private var decisionPanel: NSPanel?
    private var settingsWindowController: NSWindowController?
    
    init(
        discoveryService: BrowserDiscoveryProviding = BrowserDiscoveryService(),
        launcher: BrowserLaunching = BrowserLauncher(),
        defaultBrowserService: DefaultBrowserManaging = DefaultBrowserService(),
        ownBundleIdentifier: String? = Bundle.main.bundleIdentifier
    ) {
        self.discoveryService = discoveryService
        self.launcher = launcher
        self.defaultBrowserService = defaultBrowserService
        self.ownBundleIdentifier = ownBundleIdentifier
        super.init()
        refreshDefaultBrowserState()
    }
    
    func enqueue(urls: [URL]) {
        let valid = urls.filter { url in
            guard let scheme = url.scheme?.lowercased() else { return false }
            return scheme == "http" || scheme == "https"
        }
        guard !valid.isEmpty else { return }
        NSApp.activate(ignoringOtherApps: true)
        queue.append(contentsOf: valid)
        presentNextIfNeeded()
    }
    
    func refreshBrowsersIfNeeded() {
        guard !isRefreshingBrowsers else { return }
        isRefreshingBrowsers = true
        
        Task {
            let discovered = await discoveryService.discoverBrowsers()
            await MainActor.run {
                self.availableBrowsers = discovered
                self.isRefreshingBrowsers = false
                if discovered.isEmpty {
                    self.lastErrorMessage = "No supported browser apps were found on this Mac."
                } else {
                    self.lastErrorMessage = nil
                }
            }
        }
    }
    
    func choose(browser: BrowserApp, for decision: URLDecision) {
        Task {
            let ok = await launcher.open(decision.url, with: browser)
            await MainActor.run {
                if !ok {
                    self.lastErrorMessage = "Unable to open the selected browser for this link."
                }
                self.finishCurrentDecisionAndContinue()
            }
        }
    }
    
    func cancel(decision: URLDecision) {
        guard activeDecision?.id == decision.id else { return }
        finishCurrentDecisionAndContinue()
    }
    
    func retryBrowserScan() {
        refreshBrowsersIfNeeded()
    }

    func refreshDefaultBrowserState() {
        guard let ownBundleIdentifier else {
            isDefaultBrowser = false
            return
        }
        let defaultHTTP = defaultBrowserService.currentDefaultBrowserBundleID(for: "http")
        let defaultHTTPS = defaultBrowserService.currentDefaultBrowserBundleID(for: "https")
        isDefaultBrowser = defaultHTTP == ownBundleIdentifier && defaultHTTPS == ownBundleIdentifier
    }

    func setAsDefaultBrowser() {
        guard let ownBundleIdentifier else {
            lastErrorMessage = "Unable to determine LinkLoom bundle identifier."
            return
        }
        let ok = defaultBrowserService.setDefaultBrowser(bundleIdentifier: ownBundleIdentifier, schemes: ["http", "https"])
        if !ok {
            lastErrorMessage = "Failed to set LinkLoom as default browser. Check system permissions."
        }
        refreshDefaultBrowserState()
    }

    func openSettingsWindow() {
        if let settingsWindow = settingsWindowController?.window {
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView()
            .environmentObject(self)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 280),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "LinkLoom Settings"
        window.center()
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: settingsView)

        let controller = NSWindowController(window: window)
        settingsWindowController = controller

        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    private func presentNextIfNeeded() {
        guard activeDecision == nil else { return }
        refreshBrowsersIfNeeded()
        guard !queue.isEmpty else { return }
        let decision = URLDecision(url: queue.removeFirst())
        activeDecision = decision
        showDecisionPanel(for: decision)
    }

    private func finishCurrentDecisionAndContinue() {
        hideDecisionPanel()
        activeDecision = nil
        presentNextIfNeeded()
    }

    private func showDecisionPanel(for decision: URLDecision) {
        let content = DecisionSheetView(decision: decision)
            .environmentObject(self)

        if let decisionPanel {
            decisionPanel.contentView = NSHostingView(rootView: content)
            decisionPanel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 430),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "Choose Browser"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.center()
        panel.isReleasedWhenClosed = false
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: content)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        decisionPanel = panel
    }

    private func hideDecisionPanel() {
        decisionPanel?.orderOut(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let activeDecision else { return }
        cancel(decision: activeDecision)
    }
}
