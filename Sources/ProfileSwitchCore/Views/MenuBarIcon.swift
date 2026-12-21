import AppKit
import CoreGraphics

public enum MenuBarIcon {
    /// Original monochrome template glyph: layered browser profile windows with a user avatar dot.
    public static func templateImage() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            cg.setShouldAntialias(true)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            let stroke = NSColor.black.cgColor
            cg.setStrokeColor(stroke)
            cg.setFillColor(stroke)

            // Back window edge (top-left L-bracket)
            let back = CGMutablePath()
            back.move(to: CGPoint(x: 2.3, y: 7.0))
            back.addLine(to: CGPoint(x: 2.3, y: 12.6))
            back.addQuadCurve(to: CGPoint(x: 4.1, y: 14.4), control: CGPoint(x: 2.3, y: 14.4))
            back.addLine(to: CGPoint(x: 11.6, y: 14.4))
            cg.addPath(back)
            cg.setLineWidth(1.35)
            cg.strokePath()

            // Front rounded browser window
            let frontRect = CGRect(x: 5.2, y: 3.1, width: 10.6, height: 8.8)
            let front = CGPath(roundedRect: frontRect, cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
            cg.addPath(front)
            cg.setLineWidth(1.4)
            cg.strokePath()

            // Top window bar divider
            cg.move(to: CGPoint(x: frontRect.minX, y: frontRect.maxY - 2.6))
            cg.addLine(to: CGPoint(x: frontRect.maxX, y: frontRect.maxY - 2.6))
            cg.setLineWidth(1.1)
            cg.strokePath()

            // Tiny user profile silhouette (head + shoulders) inside front window
            let cx = frontRect.midX
            cg.fillEllipse(in: CGRect(x: cx - 1.25, y: 6.45, width: 2.5, height: 2.5))

            let shoulders = CGMutablePath()
            shoulders.addArc(
                center: CGPoint(x: cx, y: 3.65),
                radius: 2.45,
                startAngle: 0.25,
                endAngle: .pi - 0.25,
                clockwise: false
            )
            cg.addPath(shoulders)
            cg.setLineWidth(1.3)
            cg.strokePath()

            return true
        }
        image.isTemplate = true
        return image
    }
}
