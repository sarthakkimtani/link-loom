import Foundation
import AppKit

protocol BrowserLaunching {
    func open(_ url: URL, with browser: BrowserApp) async -> Bool
}

struct BrowserLauncher: BrowserLaunching {
    private let workspace: NSWorkspace
    
    init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }
    
    func open(_ url: URL, with browser: BrowserApp) async -> Bool {
        let configuration = NSWorkspace.OpenConfiguration()
        return await withCheckedContinuation { continuation in
            workspace.open([url], withApplicationAt: browser.appURL, configuration: configuration) { _, error in
                continuation.resume(returning: error == nil)
            }
        }
    }
}
