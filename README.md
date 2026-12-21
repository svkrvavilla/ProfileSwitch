# ProfileSwitch

A lightweight, native macOS menu bar app (macOS 14+) to pick your default **browser + profile** in one click and launch any profile directly without hunting through browser settings or holding modifier keys.

Website: [profileswitch.vavilla.net](https://profileswitch.vavilla.net) · Bundle ID: `net.vavilla.profileswitch`

## Install

Download the latest signed and notarized DMG from **[GitHub Releases](https://github.com/svkrvavilla/ProfileSwitch/releases/latest)**:

1. Open `ProfileSwitch-1.0.0.dmg` and drag **ProfileSwitch.app** into **Applications**.
2. Launch **ProfileSwitch** from Applications — the build is already **Developer ID-signed, Apple notarized, and stapled**, so it opens directly without Gatekeeper warnings.
3. Click the menu bar icon and choose **Set Default** if you want ProfileSwitch to route your `http`/`https` links.

## Features

- **Compact menu bar popover** — Click any profile row to make it your silent default for unmatched links, or click **`↗`** to open a window for that profile directly.
- **Per-link routing rules** (inspired by [Browser Picker](https://github.com/mertizci/browser-picker)) — Route links automatically using `ALL (AND)` / `ANY (OR)` rules with optional `NOT` negation across **8 condition types**: Host equals, Host ends with, URL contains, Path equals, Path starts with, Path contains, URL regex, and **Source app** (detected via AppleEvent sender PID — zero Accessibility needed).
- **Ask picker rules** — Trigger a lightweight picker window for ambiguous links (e.g. sign-in pages).
- **Rule tools** — Priority reordering, conflict/shadow warnings, duplicate/toggle, Import/Export JSON, and a live URL + source-app tester.
- **Separate Settings window** — Dedicated **General**, **Rules**, and **Permissions** window keeps the menu bar popover compact.
- **Zero-permission manual profiles** — Add Chromium (`Default`, `Profile 1`, ...) or Firefox (`Work`, ...) profile directories manually if you prefer not to grant Full Disk Access on macOS 27+.
- **Pinned favorites, collapsible groups & live search** — Filter by browser name, profile name, email, or profile directory.
- **Right-click actions** — Set as Default, Open Profile, Open URL from Clipboard, Pin/Unpin, Copy Profile ID, or Reveal Browser in Finder.
- **Developer ID & Hardened Runtime ready** — Auto-detects `Developer ID Application` or `Apple Development` certificates, supports notarization, and builds clean `.dmg` releases.

## Supported Browsers

- **Chromium profiles (`Local State`)**: Brave (Release, Beta, Nightly), Google Chrome (Release, Beta, Dev, Canary), Chromium, Microsoft Edge (Release, Beta, Canary), Vivaldi, Opera, Opera GX, Opera Developer, Arc, Dia, Helium, ego lite, Comet, Sidekick, Wavebox
- **Firefox / Gecko profiles (`profiles.ini`)**: Firefox, Firefox Developer Edition, Firefox Nightly, Zen, LibreWolf, Floorp, Waterfox
- **Safari profiles (`SafariTabs.db`)**: Safari and Safari Technology Preview (reads profiles read-only via SQLite when Full Disk Access is granted; targeting a specific named Safari profile uses optional macOS Automation)
- **Whole-app browsers** (no CLI profile flag or single-session design): Tor Browser, Orion, DuckDuckGo, SigmaOS

## Permissions (macOS 27.3 Notes)

- **No Accessibility permission required** (source-app matching uses standard AppleEvent `keySenderPIDAttr`).
- **Full Disk Access (optional on macOS 27.3+)**: Apple tightened access to Chrome, Brave, Edge, and Firefox data under `~/Library/Application Support/`, removed the `Privacy_AllFiles` deep-link anchor, and introduced multi-step folder-scoped Full Disk Access prompts (`Choose Folders` vs `Bypass System Protections`). Open **ProfileSwitch Settings → Permissions** for step-by-step instructions, exact browser folder paths, and live access status — or add **Manual Profiles** right below to route profiles with zero Full Disk Access.
- Signed builds (Developer ID / Apple Development) keep your Full Disk Access grant across app updates. Ad-hoc builds change their code-signature hash on every rebuild.

## Build from Source

Only needed if you want to modify or compile ProfileSwitch yourself.

```bash
chmod +x scripts/build.sh
./scripts/build.sh
```

`scripts/build.sh` automatically:
1. Generates `Resources/AppIcon.icns` via `scripts/generate_icon.swift` (if missing).
2. Builds the release binary (`--build-system native` when using Command Line Tools).
3. Wraps `dist/ProfileSwitch.app` with `Info.plist`, icon, and `http`/`https` URL handlers.
4. Signs with your `Developer ID Application` certificate (with `--options runtime --timestamp`), falling back to `Apple Development` or ad-hoc `-`.
5. Installs to `/Applications/ProfileSwitch.app`, registers with Launch Services, and launches it.

### Packaging a Release (Maintainers)

```bash
# Optional: store notarization credentials once
xcrun notarytool store-credentials "ProfileSwitch-Notary" \
  --apple-id "you@example.com" \
  --team-id "YOUR_TEAM_ID" \
  --password "app-specific-password"

# Build, sign, notarize, staple, and produce dist/ProfileSwitch-1.0.0.dmg
VERSION=1.0.0 ./scripts/build.sh --no-install --dmg --notarize ProfileSwitch-Notary
```

### Tests

```bash
swift test
```

## Project Layout

```text
├── Package.swift
├── Resources/AppIcon.icns
├── scripts/
│   ├── generate_icon.swift
│   └── build.sh
├── Sources/
│   ├── ProfileSwitch/
│   │   └── ProfileSwitchApp.swift
│   └── ProfileSwitchCore/
│       ├── Discovery/
│       ├── Models/
│       ├── Services/
│       ├── Store/
│       └── Views/
└── Tests/ProfileSwitchTests/
```

## License

MIT License — see [LICENSE](LICENSE).
