import Foundation

public enum BrowserCatalog {
    public static let knownBrowsers: [BrowserSpec] = [
        // Chromium-based browsers (read Local State JSON)
        BrowserSpec(name: "Brave", bundleID: "com.brave.Browser", engine: .chromium, supportRelativePath: "BraveSoftware/Brave-Browser"),
        BrowserSpec(name: "Brave Beta", bundleID: "com.brave.Browser.beta", engine: .chromium, supportRelativePath: "BraveSoftware/Brave-Browser-Beta"),
        BrowserSpec(name: "Brave Nightly", bundleID: "com.brave.Browser.nightly", engine: .chromium, supportRelativePath: "BraveSoftware/Brave-Browser-Nightly"),
        BrowserSpec(name: "Google Chrome", bundleID: "com.google.Chrome", engine: .chromium, supportRelativePath: "Google/Chrome"),
        BrowserSpec(name: "Chrome Beta", bundleID: "com.google.Chrome.beta", engine: .chromium, supportRelativePath: "Google/Chrome Beta"),
        BrowserSpec(name: "Chrome Dev", bundleID: "com.google.Chrome.dev", engine: .chromium, supportRelativePath: "Google/Chrome Dev"),
        BrowserSpec(name: "Chrome Canary", bundleID: "com.google.Chrome.canary", engine: .chromium, supportRelativePath: "Google/Chrome Canary"),
        BrowserSpec(name: "Chromium", bundleID: "org.chromium.Chromium", engine: .chromium, supportRelativePath: "Chromium"),
        BrowserSpec(name: "Microsoft Edge", bundleID: "com.microsoft.edgemac", engine: .chromium, supportRelativePath: "Microsoft Edge"),
        BrowserSpec(name: "Edge Beta", bundleID: "com.microsoft.edgemac.Beta", engine: .chromium, supportRelativePath: "Microsoft Edge Beta"),
        BrowserSpec(name: "Edge Canary", bundleID: "com.microsoft.edgemac.Canary", engine: .chromium, supportRelativePath: "Microsoft Edge Canary"),
        BrowserSpec(name: "Vivaldi", bundleID: "com.vivaldi.Vivaldi", engine: .chromium, supportRelativePath: "Vivaldi"),
        BrowserSpec(name: "Opera", bundleID: "com.operasoftware.Opera", engine: .chromium, supportRelativePath: "com.operasoftware.Opera"),
        BrowserSpec(name: "Opera GX", bundleID: "com.operasoftware.OperaGX", engine: .chromium, supportRelativePath: "com.operasoftware.OperaGX"),
        BrowserSpec(name: "Opera Developer", bundleID: "com.operasoftware.OperaDeveloper", engine: .chromium, supportRelativePath: "com.operasoftware.OperaDeveloper"),
        BrowserSpec(name: "Arc", bundleID: "company.thebrowser.Browser", engine: .chromium, supportRelativePath: "Arc/User Data"),
        BrowserSpec(name: "Dia", bundleID: "company.thebrowser.dia", engine: .chromium, supportRelativePath: "Dia/User Data"),
        BrowserSpec(name: "Helium", bundleID: "net.imput.helium", engine: .chromium, supportRelativePath: "net.imput.helium"),
        BrowserSpec(name: "ego lite", bundleID: "com.citrolabs.ego.lite", engine: .chromium, supportRelativePath: "Citro Labs/ego lite"),
        BrowserSpec(name: "Comet", bundleID: "ai.perplexity.comet", engine: .chromium, supportRelativePath: "Comet"),
        BrowserSpec(name: "Sidekick", bundleID: "com.pushplaylabs.sidekick", engine: .chromium, supportRelativePath: "Sidekick"),
        BrowserSpec(name: "Wavebox", bundleID: "com.bookry.wavebox", engine: .chromium, supportRelativePath: "WaveboxApp"),

        // Firefox / Gecko-based browsers (read profiles.ini)
        BrowserSpec(name: "Firefox", bundleID: "org.mozilla.firefox", engine: .firefox, supportRelativePath: "Firefox"),
        BrowserSpec(name: "Firefox Developer Edition", bundleID: "org.mozilla.firefoxdeveloperedition", engine: .firefox, supportRelativePath: "Firefox"),
        BrowserSpec(name: "Firefox Nightly", bundleID: "org.mozilla.nightly", engine: .firefox, supportRelativePath: "Firefox"),
        BrowserSpec(name: "Zen", bundleID: "app.zen-browser.zen", engine: .firefox, supportRelativePath: "zen"),
        BrowserSpec(name: "LibreWolf", bundleID: "org.mozilla.librewolf", engine: .firefox, supportRelativePath: "LibreWolf"),
        BrowserSpec(name: "Floorp", bundleID: "one.ablaze.floorp", engine: .firefox, supportRelativePath: "Floorp"),
        BrowserSpec(name: "Waterfox", bundleID: "net.waterfox.waterfox", engine: .firefox, supportRelativePath: "Waterfox"),

        // Safari (reads SafariTabs.db when Full Disk Access is granted)
        BrowserSpec(name: "Safari", bundleID: "com.apple.Safari", engine: .safari, supportRelativePath: nil),
        BrowserSpec(name: "Safari Technology Preview", bundleID: "com.apple.SafariTechnologyPreview", engine: .safari, supportRelativePath: nil),

        // Whole-app browsers (no CLI profile flag or single-session design)
        BrowserSpec(name: "Tor Browser", bundleID: "org.torproject.torbrowser", engine: .simple, supportRelativePath: nil),
        BrowserSpec(name: "Orion", bundleID: "com.kagi.kagimacOS", engine: .simple, supportRelativePath: nil),
        BrowserSpec(name: "DuckDuckGo", bundleID: "com.duckduckgo.macos.browser", engine: .simple, supportRelativePath: nil),
        BrowserSpec(name: "SigmaOS", bundleID: "com.sigmaos.sigmaos.macos", engine: .simple, supportRelativePath: nil),
    ]
}
