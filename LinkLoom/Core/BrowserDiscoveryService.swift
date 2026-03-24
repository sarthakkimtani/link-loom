import Foundation
import AppKit

protocol BrowserDiscoveryProviding {
    func discoverBrowsers() async -> [BrowserApp]
}

struct BrowserDiscoveryService: BrowserDiscoveryProviding {
    private let workspace: NSWorkspace
    private let excludedBundleIdentifier: String?
    
    init(workspace: NSWorkspace = .shared, excludedBundleIdentifier: String? = Bundle.main.bundleIdentifier) {
        self.workspace = workspace
        self.excludedBundleIdentifier = excludedBundleIdentifier
    }
    
    func discoverBrowsers() async -> [BrowserApp] {
        await MainActor.run {
            guard let probeURL = URL(string: "https://example.com") else {
                return []
            }
            let urls = workspace.urlsForApplications(toOpen: probeURL)
            var seen = Set<String>()
            var result: [BrowserApp] = []
            
            for appURL in urls {
                guard let bundle = Bundle(url: appURL) else { continue }
                guard let bundleIdentifier = bundle.bundleIdentifier else { continue }
                guard bundleIdentifier != excludedBundleIdentifier else { continue }
                guard !seen.contains(bundleIdentifier) else { continue }
                
                let appName = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
                ?? appURL.deletingPathExtension().lastPathComponent
                
                let icon = workspace.icon(forFile: appURL.path)
                icon.size = NSSize(width: 20, height: 20)
                
                result.append(
                    BrowserApp(
                        name: appName,
                        bundleIdentifier: bundleIdentifier,
                        appURL: appURL,
                        icon: icon
                    )
                )
                seen.insert(bundleIdentifier)
            }
            
            return result.sorted {
                if $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedSame {
                    return $0.bundleIdentifier < $1.bundleIdentifier
                }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
    }
}
