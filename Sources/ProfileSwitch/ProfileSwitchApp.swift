import AppKit
import Carbon.HIToolbox
import ProfileSwitchCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @MainActor
    private func ensureWindowHooks() {
        let store = BrowserStore.shared
        if store.onOpenSettings == nil {
            store.onOpenSettings = { tab in
                SettingsWindowController.shared.show(tab: tab)
            }
        }
        if store.onOpenPicker == nil {
            store.onOpenPicker = { request in
                QuickPickerWindowController.shared.show(request: request)
            }
        }
        if store.onClosePicker == nil {
            store.onClosePicker = {
                QuickPickerWindowController.shared.hide()
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        Task { @MainActor in
            self.ensureWindowHooks()
        }
    }

    @objc private func handleGetURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: urlString) else {
            return
        }

        var sourceBundleID: String?
        if let pidDescriptor = event.attributeDescriptor(forKeyword: keySenderPIDAttr) {
            let pid = pid_t(pidDescriptor.int32Value)
            if pid > 0 {
                sourceBundleID = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
            }
        }

        Task { @MainActor in
            self.ensureWindowHooks()
            BrowserStore.shared.handleIncomingURLs([url], sourceBundleID: sourceBundleID)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in
            self.ensureWindowHooks()
            BrowserStore.shared.handleIncomingURLs(urls, sourceBundleID: nil)
        }
    }
}

@main
struct ProfileSwitchApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var store = BrowserStore.shared
    @ObservedObject private var rulesStore = RulesStore.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(store: store, rulesStore: rulesStore)
        } label: {
            Image(nsImage: MenuBarIcon.templateImage())
                .renderingMode(.template)
                .opacity(store.isSystemDefault ? 1.0 : 0.65)
                .accessibilityLabel(store.selectedProfile?.summaryLabel ?? "ProfileSwitch")
                .help(store.selectedProfile?.summaryLabel ?? "ProfileSwitch")
        }
        .menuBarExtraStyle(.window)
    }
}
