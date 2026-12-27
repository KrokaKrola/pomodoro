import AppKit
import SwiftUI

struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        let engine = model.engine
        let style = model.preferences.values.menuBarStyle
        let isIdle = engine.status == .idle
        let showsTime = !isIdle && !model.liveActivity.isShowing

        Image(nsImage: .menuBarItem(
            icon: style.image(fractionRemaining: isIdle ? 1 : engine.fractionRemaining),
            time: showsTime ? engine.clockText : nil))
        .accessibilityLabel(isIdle ? "Pomodoro" : "\(engine.stage.title), \(engine.clockText)")
    }
}

extension MenuBarStyle {
    var title: String {
        switch self {
        case .ring: "Progress ring"
        case .timer: "Timer"
        case .hourglass: "Hourglass"
        }
    }

    func image(fractionRemaining: Double) -> NSImage {
        switch self {
        case .ring: .progressRing(fractionRemaining)
        case .timer: .menuBarSymbol("timer")
        case .hourglass: .menuBarSymbol("hourglass")
        }
    }
}

private extension NSImage {
    static func menuBarSymbol(_ name: String) -> NSImage {
        let size = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(size) ?? NSImage()
        image.isTemplate = true
        return image
    }

    static func progressRing(_ fraction: Double) -> NSImage {
        template(NSSize(width: 16, height: 16)) { bounds in
            let center = NSPoint(x: bounds.midX, y: bounds.midY)
            let radius = bounds.width / 2 - 1.5
            func arc(_ fraction: Double, alpha: Double) {
                let path = NSBezierPath()
                path.appendArc(withCenter: center, radius: radius, startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
                path.lineWidth = 2.2
                path.lineCapStyle = .round
                NSColor.black.withAlphaComponent(alpha).setStroke()
                path.stroke()
            }
            arc(0.9999, alpha: 0.3)
            if fraction > 0 { arc(min(fraction, 0.9999), alpha: 1) }
            NSColor.black.setFill()
            NSBezierPath(ovalIn: NSRect(x: center.x - 1.75, y: center.y - 1.75, width: 3.5, height: 3.5)).fill()
        }
    }

    /// One image for icon and time: the menu bar ignores `monospacedDigit()`, so plain text
    /// would change width every second and shift the neighboring icons.
    static func menuBarItem(icon: NSImage, time: String?) -> NSImage {
        guard let time else { return icon }
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
        let text = NSAttributedString(string: time, attributes: [.font: font])
        let gap: CGFloat = 5
        let height = max(icon.size.height, text.size().height).rounded(.up)
        let size = NSSize(width: (icon.size.width + gap + text.size().width).rounded(.up), height: height)
        return template(size) { bounds in
            icon.draw(in: NSRect(x: 0, y: (height - icon.size.height) / 2, width: icon.size.width, height: icon.size.height))
            text.draw(at: NSPoint(x: icon.size.width + gap, y: (bounds.height - text.size().height) / 2))
        }
    }

    static func template(_ size: NSSize, draw: @escaping (NSRect) -> Void) -> NSImage {
        let image = NSImage(size: size, flipped: false) { bounds in
            draw(bounds)
            return true
        }
        image.isTemplate = true
        return image
    }
}
