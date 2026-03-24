import Foundation
import AppKit

struct BrowserApp: Identifiable {
    let id: String
    let name: String
    let bundleIdentifier: String
    let appURL: URL
    let icon: NSImage
    
    init(name: String, bundleIdentifier: String, appURL: URL, icon: NSImage) {
        self.id = bundleIdentifier
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.appURL = appURL
        self.icon = icon
    }
}

struct URLDecision: Identifiable, Equatable {
    let id = UUID()
    let url: URL
}
