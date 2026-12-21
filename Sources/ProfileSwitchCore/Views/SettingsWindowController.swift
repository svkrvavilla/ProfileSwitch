import AppKit
import SwiftUI

@MainActor
public final class SettingsWindowController: NSWindowController {
    public static let shared = SettingsWindowController()

    private let store: BrowserStore
    private let rulesStore: RulesStore

    private init(store: BrowserStore? = nil, rulesStore: RulesStore? = nil) {
        let resolvedStore = store ?? .shared
        let resolvedRules = rulesStore ?? .shared
        self.store = resolvedStore
        self.rulesStore = resolvedRules

        let rootView = SettingsWindowView(store: resolvedStore, rulesStore: resolvedRules)
        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "ProfileSwitch Settings"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 780, height: 560))
        window.minSize = NSSize(width: 680, height: 480)
        window.center()
        window.isReleasedWhenClosed = false
        window.toolbarStyle = .unified

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func show(tab: SettingsTab) {
        store.selectedSettingsTab = tab
        store.refreshAll()
        if let window {
            window.title = "ProfileSwitch — \(tab.title)"
            if !window.isVisible {
                window.center()
            }
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }
}

@MainActor
public final class QuickPickerWindowController: NSWindowController {
    public static let shared = QuickPickerWindowController()

    private let store: BrowserStore

    private init(store: BrowserStore? = nil) {
        let resolvedStore = store ?? .shared
        self.store = resolvedStore

        let rootView = QuickPickerView(store: resolvedStore)
        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "Open Link With..."
        window.styleMask = [.titled, .closable]
        window.setContentSize(NSSize(width: 380, height: 400))
        window.level = .floating
        window.center()
        window.isReleasedWhenClosed = false

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func show(request: PickerRequest) {
        store.activePickerRequest = request
        if let window {
            window.center()
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    public func hide() {
        window?.orderOut(nil)
    }
}
