#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT_DIR}"

APP_NAME="ProfileSwitch"
BUNDLE_ID="${BUNDLE_ID:-net.vavilla.profileswitch}"
VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
COPYRIGHT="${COPYRIGHT:-© 2026 Sai Vinay Kumar Reddy Vavilla. MIT License.}"

APP_BUNDLE="${ROOT_DIR}/dist/${APP_NAME}.app"
INSTALL_PATH="/Applications/${APP_NAME}.app"
ICON_PATH="${ROOT_DIR}/Resources/AppIcon.icns"

DO_INSTALL=1
DO_LAUNCH=1
DO_DMG=0
NOTARY_PROFILE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --no-install)
            DO_INSTALL=0
            DO_LAUNCH=0
            shift
            ;;
        --no-launch)
            DO_LAUNCH=0
            shift
            ;;
        --dmg)
            DO_DMG=1
            shift
            ;;
        --notarize)
            NOTARY_PROFILE="${2:-}"
            if [[ -z "${NOTARY_PROFILE}" ]]; then
                echo "Error: --notarize requires a notarytool keychain profile name." >&2
                exit 1
            fi
            shift 2
            ;;
        -h|--help)
            cat <<USAGE
Usage: ./scripts/build.sh [options]

Options:
  --no-install              Build and sign in dist/ only
  --no-launch               Install to /Applications without launching
  --dmg                     Create dist/${APP_NAME}-${VERSION}.dmg
  --notarize <profile>      Notarize and staple via xcrun notarytool
  -h, --help                Show this help

Environment variables:
  SIGN_IDENTITY             Explicit codesign identity (default: auto-detect Developer ID, then Apple Development, else ad-hoc)
  BUNDLE_ID                 Override CFBundleIdentifier (default: ${BUNDLE_ID})
  VERSION                   Override CFBundleShortVersionString (default: ${VERSION})
  BUILD_NUMBER              Override CFBundleVersion (default: ${BUILD_NUMBER})
USAGE
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

# Auto-detect best signing identity if not explicitly set.
if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null || true)"
    DEV_ID="$(echo "${IDENTITIES}" | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -n 1 || true)"
    APPLE_DEV="$(echo "${IDENTITIES}" | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -n 1 || true)"
    if [[ -n "${DEV_ID}" ]]; then
        SIGN_IDENTITY="${DEV_ID}"
    elif [[ -n "${APPLE_DEV}" ]]; then
        SIGN_IDENTITY="${APPLE_DEV}"
    else
        SIGN_IDENTITY="-"
    fi
fi

echo "==> Generating app icon (if missing)..."
if [[ ! -f "${ICON_PATH}" ]]; then
    swift "${ROOT_DIR}/scripts/generate_icon.swift"
fi

echo "==> Building ${APP_NAME} ${VERSION} (${BUILD_NUMBER})..."
if [[ "$(xcode-select -p 2>/dev/null || true)" == "/Library/Developer/CommandLineTools" ]]; then
    swift build --build-system native -c release
else
    swift build -c release
fi

echo "==> Bundling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"

cp "${ROOT_DIR}/.build/release/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
if [[ -f "${ICON_PATH}" ]]; then
    cp "${ICON_PATH}" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
fi

cat > "${APP_BUNDLE}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>${COPYRIGHT}</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>ProfileSwitch optionally controls Safari and System Events only when opening a link in a specific named Safari profile.</string>
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleURLName</key>
            <string>Web site URL</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>http</string>
                <string>https</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

sign_with_retry() {
    local target="$1"
    shift
    local attempt=1
    while [[ ${attempt} -le 3 ]]; do
        if codesign "$@" "${target}"; then
            return 0
        fi
        echo "    codesign attempt ${attempt} failed, retrying in 3s..."
        sleep 3
        attempt=$((attempt + 1))
    done
    return 1
}

echo "==> Signing with identity: ${SIGN_IDENTITY}"
if [[ "${SIGN_IDENTITY}" == "-" ]]; then
    echo "    (warning: ad-hoc signature changes on rebuild and resets macOS privacy permissions)"
    codesign --force --deep --sign - "${APP_BUNDLE}"
else
    sign_with_retry "${APP_BUNDLE}" --force --deep --options runtime --timestamp --sign "${SIGN_IDENTITY}"
fi

codesign --verify --deep --strict --verbose=1 "${APP_BUNDLE}"

if [[ -n "${NOTARY_PROFILE}" ]]; then
    ZIP_PATH="${ROOT_DIR}/dist/${APP_NAME}-${VERSION}.zip"
    rm -f "${ZIP_PATH}"
    echo "==> Archiving for notarization..."
    ditto -c -k --keepParent "${APP_BUNDLE}" "${ZIP_PATH}"
    echo "==> Submitting to Apple Notary Service (profile: ${NOTARY_PROFILE})..."
    xcrun notarytool submit "${ZIP_PATH}" --keychain-profile "${NOTARY_PROFILE}" --wait
    echo "==> Stapling notarization ticket..."
    xcrun stapler staple "${APP_BUNDLE}"
    xcrun stapler validate "${APP_BUNDLE}"
    rm -f "${ZIP_PATH}"
fi

if [[ "${DO_DMG}" -eq 1 ]]; then
    DMG_PATH="${ROOT_DIR}/dist/${APP_NAME}-${VERSION}.dmg"
    STAGE_DIR="${ROOT_DIR}/dist/dmg-stage"
    echo "==> Creating ${DMG_PATH}..."
    rm -rf "${STAGE_DIR}" "${DMG_PATH}"
    mkdir -p "${STAGE_DIR}"
    cp -R "${APP_BUNDLE}" "${STAGE_DIR}/${APP_NAME}.app"
    ln -s /Applications "${STAGE_DIR}/Applications"
    hdiutil create -volname "${APP_NAME}" -srcfolder "${STAGE_DIR}" -ov -format UDZO "${DMG_PATH}" >/dev/null
    rm -rf "${STAGE_DIR}"
    if [[ "${SIGN_IDENTITY}" != "-" ]]; then
        sign_with_retry "${DMG_PATH}" --force --timestamp --sign "${SIGN_IDENTITY}"
    fi
    if [[ -n "${NOTARY_PROFILE}" ]]; then
        xcrun notarytool submit "${DMG_PATH}" --keychain-profile "${NOTARY_PROFILE}" --wait
        xcrun stapler staple "${DMG_PATH}"
    fi
    echo "    Created ${DMG_PATH}"
fi

if [[ "${DO_INSTALL}" -eq 1 ]]; then
    echo "==> Installing to ${INSTALL_PATH}..."
    pkill -x "${APP_NAME}" 2>/dev/null || true
    sleep 0.3
    rm -rf "${INSTALL_PATH}"
    ditto "${APP_BUNDLE}" "${INSTALL_PATH}"
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "${INSTALL_PATH}"

    if [[ "${DO_LAUNCH}" -eq 1 ]]; then
        echo "==> Launching ${INSTALL_PATH}..."
        open "${INSTALL_PATH}"
    fi
fi

echo "==> Done."
