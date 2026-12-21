import AppKit
import CoreGraphics
import Foundation

// Renders Resources/AppIcon.icns using CoreGraphics:
// Warm obsidian-to-violet/coral macOS squircle with overlapping browser profile window cards.
let fileManager = FileManager.default
let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let resourcesURL = rootURL.appendingPathComponent("Resources")
let iconsetURL = resourcesURL.appendingPathComponent("AppIcon.iconset")
let icnsURL = resourcesURL.appendingPathComponent("AppIcon.icns")

try? fileManager.removeItem(at: iconsetURL)
try fileManager.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

func drawIcon(size: CGFloat) -> NSBitmapImageRep {
    let px = Int(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    let cg = context.cgContext

    cg.setShouldAntialias(true)
    cg.setAllowsAntialiasing(true)
    cg.interpolationQuality = .high

    let s = size
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    // Apple HIG squircle (~824/1024)
    let inset = s * (100.0 / 1024.0)
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = rect.width * 0.2237
    let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Outer shadow
    cg.saveGState()
    cg.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.044,
        color: CGColor(red: 0.06, green: 0.03, blue: 0.12, alpha: 0.40)
    )
    cg.addPath(squircle)
    cg.setFillColor(CGColor(red: 0.12, green: 0.09, blue: 0.20, alpha: 1.0))
    cg.fillPath()
    cg.restoreGState()

    // Background gradient (deep plum-slate -> warm berry-violet -> vibrant coral-orange)
    cg.saveGState()
    cg.addPath(squircle)
    cg.clip()

    let bgColors = [
        CGColor(red: 0.14, green: 0.10, blue: 0.25, alpha: 1.0),
        CGColor(red: 0.36, green: 0.16, blue: 0.38, alpha: 1.0),
        CGColor(red: 0.90, green: 0.36, blue: 0.24, alpha: 1.0),
    ] as CFArray
    let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.56, 1.0])!
    cg.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY),
        options: []
    )

    // Soft warm sunrise glow at bottom-right
    let glowColors = [
        CGColor(red: 1.0, green: 0.72, blue: 0.36, alpha: 0.42),
        CGColor(red: 1.0, green: 0.42, blue: 0.26, alpha: 0.0),
    ] as CFArray
    let glowGrad = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0])!
    cg.drawRadialGradient(
        glowGrad,
        startCenter: CGPoint(x: s * 0.72, y: s * 0.28),
        startRadius: 0,
        endCenter: CGPoint(x: s * 0.72, y: s * 0.28),
        endRadius: s * 0.48,
        options: []
    )

    // Subtle specular rim
    cg.addPath(squircle)
    cg.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.18))
    cg.setLineWidth(max(1.0, s * 0.014))
    cg.strokePath()
    cg.restoreGState()

    // Back browser window card (tilted/offset slightly up-left, translucent frosted look)
    cg.saveGState()
    let backRect = CGRect(x: s * 0.22, y: s * 0.37, width: s * 0.46, height: s * 0.37)
    let backRadius = s * 0.052
    let backPath = CGPath(roundedRect: backRect, cornerWidth: backRadius, cornerHeight: backRadius, transform: nil)
    cg.setShadow(
        offset: CGSize(width: 0, height: -s * 0.014),
        blur: s * 0.032,
        color: CGColor(red: 0.05, green: 0.02, blue: 0.10, alpha: 0.28)
    )
    cg.addPath(backPath)
    cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.36))
    cg.fillPath()
    cg.restoreGState()

    cg.saveGState()
    cg.addPath(backPath)
    cg.clip()
    // Back window header bar
    cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.22))
    cg.fill(CGRect(x: backRect.minX, y: backRect.maxY - s * 0.082, width: backRect.width, height: s * 0.082))
    // Subtle traffic dots
    let backDotR = s * 0.015
    for i in 0..<3 {
        cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.55))
        cg.fillEllipse(in: CGRect(
            x: backRect.minX + s * 0.042 + CGFloat(i) * s * 0.042 - backDotR,
            y: backRect.maxY - s * 0.041 - backDotR,
            width: backDotR * 2,
            height: backDotR * 2
        ))
    }
    cg.restoreGState()

    cg.addPath(backPath)
    cg.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.45))
    cg.setLineWidth(max(0.75, s * 0.009))
    cg.strokePath()

    // Front browser window card (crisp solid white/ivory glass, offset down-right)
    let frontRect = CGRect(x: s * 0.32, y: s * 0.25, width: s * 0.47, height: s * 0.38)
    let frontRadius = s * 0.056
    let frontPath = CGPath(roundedRect: frontRect, cornerWidth: frontRadius, cornerHeight: frontRadius, transform: nil)

    cg.saveGState()
    cg.setShadow(
        offset: CGSize(width: 0, height: -s * 0.022),
        blur: s * 0.05,
        color: CGColor(red: 0.08, green: 0.02, blue: 0.12, alpha: 0.42)
    )
    cg.addPath(frontPath)
    cg.setFillColor(CGColor(red: 0.99, green: 0.98, blue: 0.97, alpha: 0.97))
    cg.fillPath()
    cg.restoreGState()

    cg.saveGState()
    cg.addPath(frontPath)
    cg.clip()

    // Front window top bar
    let barH = s * 0.088
    cg.setFillColor(CGColor(red: 0.93, green: 0.91, blue: 0.92, alpha: 1.0))
    cg.fill(CGRect(x: frontRect.minX, y: frontRect.maxY - barH, width: frontRect.width, height: barH))

    // Divider line
    cg.setFillColor(CGColor(red: 0.80, green: 0.77, blue: 0.80, alpha: 0.6))
    cg.fill(CGRect(x: frontRect.minX, y: frontRect.maxY - barH, width: frontRect.width, height: max(0.75, s * 0.005)))

    // Crisp macOS window dots (coral, amber, emerald)
    let dotR = s * 0.017
    let dotColors = [
        CGColor(red: 1.0, green: 0.37, blue: 0.34, alpha: 1.0),
        CGColor(red: 1.0, green: 0.74, blue: 0.18, alpha: 1.0),
        CGColor(red: 0.16, green: 0.79, blue: 0.35, alpha: 1.0),
    ]
    for (i, col) in dotColors.enumerated() {
        cg.setFillColor(col)
        cg.fillEllipse(in: CGRect(
            x: frontRect.minX + s * 0.048 + CGFloat(i) * s * 0.046 - dotR,
            y: frontRect.maxY - barH * 0.5 - dotR,
            width: dotR * 2,
            height: dotR * 2
        ))
    }

    // Minimal address bar pill in top bar
    let pillRect = CGRect(
        x: frontRect.minX + s * 0.195,
        y: frontRect.maxY - barH * 0.72,
        width: frontRect.width - s * 0.24,
        height: barH * 0.44
    )
    let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillRect.height * 0.5, cornerHeight: pillRect.height * 0.5, transform: nil)
    cg.addPath(pillPath)
    cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.9))
    cg.fillPath()

    // Profile avatar badge centered inside the front browser viewport
    let bodyCenterX = frontRect.midX
    let bodyCenterY = frontRect.minY + (frontRect.height - barH) * 0.5
    let avatarR = s * 0.105
    let avatarRect = CGRect(x: bodyCenterX - avatarR, y: bodyCenterY - avatarR, width: avatarR * 2, height: avatarR * 2)

    cg.saveGState()
    let avatarPath = CGPath(ellipseIn: avatarRect, transform: nil)
    cg.addPath(avatarPath)
    cg.clip()
    let badgeColors = [
        CGColor(red: 0.98, green: 0.44, blue: 0.24, alpha: 1.0),
        CGColor(red: 0.58, green: 0.22, blue: 0.68, alpha: 1.0),
    ] as CFArray
    let badgeGrad = CGGradient(colorsSpace: colorSpace, colors: badgeColors, locations: [0.0, 1.0])!
    cg.drawLinearGradient(
        badgeGrad,
        start: CGPoint(x: avatarRect.minX, y: avatarRect.maxY),
        end: CGPoint(x: avatarRect.maxX, y: avatarRect.minY),
        options: []
    )

    // Minimalist person silhouette inside the badge
    cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.96))
    let headR = avatarR * 0.31
    cg.fillEllipse(in: CGRect(
        x: bodyCenterX - headR,
        y: bodyCenterY + avatarR * 0.08,
        width: headR * 2,
        height: headR * 2
    ))
    let shoulderW = avatarR * 1.18
    let shoulderH = avatarR * 0.95
    cg.fillEllipse(in: CGRect(
        x: bodyCenterX - shoulderW * 0.5,
        y: bodyCenterY - avatarR * 1.06,
        width: shoulderW,
        height: shoulderH
    ))
    cg.restoreGState()

    cg.restoreGState()

    // Crisp rim on front card
    cg.addPath(frontPath)
    cg.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.85))
    cg.setLineWidth(max(0.75, s * 0.008))
    cg.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let variants: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (filename, size) in variants {
    let rep = drawIcon(size: size)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: iconsetURL.appendingPathComponent(filename))
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetURL.path, "-o", icnsURL.path]
try process.run()
process.waitUntilExit()
guard process.terminationStatus == 0 else {
    fputs("iconutil failed with status \(process.terminationStatus)\n", stderr)
    exit(1)
}

try? fileManager.removeItem(at: iconsetURL)
print("Generated \(icnsURL.path)")
