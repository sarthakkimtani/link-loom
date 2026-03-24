import Foundation
import CoreServices

protocol DefaultBrowserManaging {
    func currentDefaultBrowserBundleID(for scheme: String) -> String?
    func setDefaultBrowser(bundleIdentifier: String, schemes: [String]) -> Bool
}

struct DefaultBrowserService: DefaultBrowserManaging {
    func currentDefaultBrowserBundleID(for scheme: String) -> String? {
        guard let value = LSCopyDefaultHandlerForURLScheme(scheme as CFString)?.takeRetainedValue() else {
            return nil
        }
        return value as String
    }

    func setDefaultBrowser(bundleIdentifier: String, schemes: [String]) -> Bool {
        for scheme in schemes {
            let status = LSSetDefaultHandlerForURLScheme(scheme as CFString, bundleIdentifier as CFString)
            if status != noErr {
                return false
            }
        }
        return true
    }
}
