import SwiftUI
import AppKit

@main
struct LinkLoomApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var coordinator = URLDispatchCoordinator.shared
    
    var body: some Scene {
        MenuBarExtra("LinkLoom", systemImage: "link") {
            MenuContentView()
                .environmentObject(coordinator)
        }
        
        Settings {
            SettingsView()
                .environmentObject(coordinator)
                .frame(width: 480, height: 240)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        URLDispatchCoordinator.shared.refreshDefaultBrowserState()
    }
    
    func applicationWillBecomeActive(_ notification: Notification) {
        URLDispatchCoordinator.shared.refreshDefaultBrowserState()
    }
    
    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        guard let url = URL(string: filename) else {
            return false
        }
        URLDispatchCoordinator.shared.enqueue(urls: [url])
        return true
    }
    
    func application(_ application: NSApplication, open urls: [URL]) {
        URLDispatchCoordinator.shared.enqueue(urls: urls)
    }
}

struct MenuContentView: View {
    @EnvironmentObject private var coordinator: URLDispatchCoordinator
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if coordinator.isDefaultBrowser {
                Label("Default browser is active", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Set LinkLoom as Default Browser") {
                    coordinator.setAsDefaultBrowser()
                }
            }
            
            Button("Refresh Status") {
                coordinator.refreshDefaultBrowserState()
            }
            
            if #available(macOS 14, *) {
                SettingsLink {
                    Text("Open Settings")
                }
            } else {
                Button("Open Settings") {
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                }
            }
            
            Divider()
            
            Button("Quit LinkLoom") {
                NSApp.terminate(nil)
            }
        }
        .padding(14)
        .frame(width: 260)
        .onAppear {
            coordinator.refreshDefaultBrowserState()
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var coordinator: URLDispatchCoordinator
    
    var body: some View {
        VStack(spacing: 14) {
            Text("LinkLoom")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
            Text("Choose which browser opens every incoming web link.")
                .foregroundStyle(.secondary)
            if coordinator.isDefaultBrowser {
                Label("LinkLoom is your default browser", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Set LinkLoom as Default Browser") {
                    coordinator.setAsDefaultBrowser()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .onAppear {
            coordinator.refreshDefaultBrowserState()
        }
    }
}
