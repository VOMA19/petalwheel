import AppKit
import SwiftUI

/// The "Purple Glow" palette: a violet accent plus a cool analogous family of category colours
/// (violet, indigo, magenta, fuchsia, periwinkle, blue periwinkle, lavender) on dark glass.
/// Every colour is a light/dark pair resolved by the current appearance. Petalwheel's own windows force
/// Dark Aqua (see `KQWindowing.darkGlass`); the light halves are cool neutrals for anything that follows the system.
/// The slot names (ember, leaf, honey…) are kept from the old Grove palette because the editors reference them.
enum KQPalette {
    /// sRGB colour from a 0xRRGGBB literal.
    static func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    /// Appearance-dependent colour: `light` in Aqua, `dark` in Dark Aqua.
    static func dynamic(_ name: String, light: UInt32, dark: UInt32) -> NSColor {
        let l = rgb(light), d = rgb(dark)
        return NSColor(name: NSColor.Name("kq." + name)) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? d : l
        }
    }

    // Raw palette (light / dark)
    /// Violet: the primary accent and the Convert category.
    static let ember = dynamic("ember", light: 0x7C3AED, dark: 0x8B5CF6)
    /// Accent-coloured text on window backgrounds: deep violet (light) / glow lilac (dark).
    static let peel = dynamic("peel", light: 0x6D28D9, dark: 0xC084FC)
    /// Surface tint: cool lilac-grey (light) / raised dark glass (dark).
    static let pith = dynamic("pith", light: 0xF3F2F8, dark: 0x151022)
    /// Indigo (Optimize).
    static let leaf = dynamic("leaf", light: 0x4F46E5, dark: 0x6D78F5)
    /// Magenta (Edit).
    static let honey = dynamic("honey", light: 0xA21CAF, dark: 0xD45BF0)
    /// Cool fuchsia (Combine & Split).
    static let terracotta = dynamic("terracotta", light: 0xBE185D, dark: 0xF25AB8)
    /// Periwinkle (Extract).
    static let denim = dynamic("denim", light: 0x4C63D2, dark: 0xA6B9FF)
    /// Blue periwinkle (Share & Files): bluer than Indigo, deeper than Periwinkle.
    static let lagoon = dynamic("lagoon", light: 0x3B5BC4, dark: 0x7A9CF8)
    /// Lavender (Presets).
    static let driftwood = dynamic("driftwood", light: 0x7C6BA8, dark: 0xCDBDFF)
    static let ink = dynamic("ink", light: 0x17131F, dark: 0xF5F3FF)
    static let inkSecondary = dynamic("inkSecondary", light: 0x5E566E, dark: 0xA79BBF)
    static let brick = dynamic("brick", light: 0xDC2650, dark: 0xFB7185)
    /// Dark glass base, its mid tone and its raised panel tone (appearance-independent).
    static let graphite = rgb(0x0D0A14)
    static let graphiteMid = rgb(0x151022)
    static let graphiteRaised = rgb(0x1D1630)

    // Fixed (non-dynamic) values for surfaces that stay dark in both appearances (the fan).
    enum Dark {
        static let ember = rgb(0x8B5CF6)
        /// Deep violet fill under light text (count badge).
        static let peel = rgb(0x6D28D9)
        static let leaf = rgb(0x6D78F5)
        static let honey = rgb(0xD45BF0)
        static let terracotta = rgb(0xF25AB8)
        static let denim = rgb(0xA6B9FF)
        static let lagoon = rgb(0x7A9CF8)
        static let driftwood = rgb(0xCDBDFF)
        static let ink = rgb(0x0D0A14)
        static let text = rgb(0xF5F3FF)
        static let textSecondary = rgb(0xA79BBF)
        /// Soft glow / hover tone.
        static let glow = rgb(0xC084FC)
        /// Thin rim light on the active element.
        static let rimLight = rgb(0xE879F9)
        /// Lavender used, at low alpha, for sheens and hairlines on glass instead of pure white.
        static let haze = rgb(0xEDE9FE)
        /// Drop shadow: deep black with a faint violet cast.
        static let shadow = rgb(0x05020C)
    }
}

/// Shared look & feel for Petalwheel's windows: semantic colour tokens plus metrics.
enum KQTheme {
    // MARK: Semantic tokens (NSColor)

    /// Violet: tints, strokes, selection rings and fills that carry dark text.
    static let accentNS = KQPalette.ember
    /// Accent-coloured text/icons on window backgrounds: readable at small sizes.
    static let accentTextNS = KQPalette.peel
    /// Fill of prominent buttons and selected chips (light text on top, ≥ 5:1).
    static let accentProminentFillNS = KQPalette.dynamic("accentProminentFill", light: 0x6D28D9, dark: 0x7C3AED)
    /// Pressed state of the prominent fill.
    static let accentProminentPressedNS = KQPalette.dynamic("accentProminentPressed", light: 0x5B21B6, dark: 0x6D28D9)
    /// Text/icons on `accentProminentFill`.
    static let onAccentProminentNS = KQPalette.dynamic("onAccentProminent", light: 0xFFFFFF, dark: 0xF5F3FF)
    /// Surface tint washed over materials.
    static let surfaceTintNS = KQPalette.pith
    /// Status colours, kept outside the category family so they stay recognisable: mint, amber, rose.
    static let successNS = KQPalette.dynamic("success", light: 0x0F8A6A, dark: 0x5EEAD4)
    static let warningNS = KQPalette.dynamic("warning", light: 0xA16207, dark: 0xFCD34D)
    static let dangerNS = KQPalette.brick
    /// Dark text on any palette fill (violet, indigo, magenta…), in both appearances.
    static let textOnFillNS = KQPalette.dynamic("textOnFill", light: 0x17131F, dark: 0x0D0A14)

    // MARK: Semantic tokens (SwiftUI)

    static let accent = Color(nsColor: accentNS)
    static let accentText = Color(nsColor: accentTextNS)
    static let accentProminentFill = Color(nsColor: accentProminentFillNS)
    static let accentProminentPressed = Color(nsColor: accentProminentPressedNS)
    static let onAccentProminent = Color(nsColor: onAccentProminentNS)
    static let surfaceTint = Color(nsColor: surfaceTintNS)
    static let success = Color(nsColor: successNS)
    static let warning = Color(nsColor: warningNS)
    static let danger = Color(nsColor: dangerNS)
    static let textOnFill = Color(nsColor: textOnFillNS)
    static let ink = Color(nsColor: KQPalette.ink)
    static let inkSecondary = Color(nsColor: KQPalette.inkSecondary)

    // Dark glass (appearance-independent)
    static let glassBase = Color(nsColor: KQPalette.graphite)
    static let glassMid = Color(nsColor: KQPalette.graphiteMid)
    static let glassRaised = Color(nsColor: KQPalette.graphiteRaised)
    /// Primary text/icons on dark glass.
    static let glassText = Color(nsColor: KQPalette.Dark.text)
    static let glow = Color(nsColor: KQPalette.Dark.glow)
    static let rimLight = Color(nsColor: KQPalette.Dark.rimLight)

    // Category colours
    static let convert = Color(nsColor: KQPalette.ember)
    static let optimize = Color(nsColor: KQPalette.leaf)
    static let edit = Color(nsColor: KQPalette.honey)
    static let combine = Color(nsColor: KQPalette.terracotta)
    static let extract = Color(nsColor: KQPalette.denim)
    static let share = Color(nsColor: KQPalette.lagoon)
    static let presets = Color(nsColor: KQPalette.driftwood)

    /// Deep end of the accent (fixed) for illustrations.
    static let accentDeep = Color(nsColor: KQPalette.rgb(0x5B21B6))
    /// Icon-tile gradient (violet → deep violet) under white glyphs; identical in both appearances, like an app icon.
    static let gradient = LinearGradient(colors: [Color(nsColor: KQPalette.Dark.ember), accentDeep],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)
    static let corner: CGFloat = 14
    static let spacing: CGFloat = 12
    static let padding: CGFloat = 16
}

/// Material background usable as a SwiftUI view.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blending
        v.state = .active
        return v
    }

    func updateNSView(_ v: NSVisualEffectView, context: Context) {
        v.material = material
        v.blendingMode = blending
    }
}

/// Prominent accent button: deep violet with light text.
struct KQProminentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(KQTheme.onAccentProminent)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(configuration.isPressed ? KQTheme.accentProminentPressed : KQTheme.accentProminentFill))
            .contentShape(Rectangle())
    }
}

/// Subtle secondary button style.
struct KQSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(configuration.isPressed ? 0.16 : 0.08)))
            .contentShape(Rectangle())
    }
}

/// An NSPanel that can become key (needed for text fields in borderless/non-activating panels).
final class KQPanel: NSPanel {
    var allowsKey = true

    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask,
                  backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
        appearance = KQWindowing.darkGlass
    }

    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }
}

enum KQWindowing {
    /// Every Petalwheel window and panel is dark glass, whatever the system appearance.
    static let darkGlass = NSAppearance(named: .darkAqua)

    /// Brings the accessory app forward so its windows can take focus.
    static func activate() {
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Screen under the mouse pointer (falls back to main).
    static var mouseScreen: NSScreen? {
        let p = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(p, $0.frame, false) } ?? NSScreen.main
    }

    /// Frame of `size` centered near the mouse, clamped to the visible frame.
    static func frameNearMouse(size: NSSize, offset: NSPoint = .zero) -> NSRect {
        let p = NSEvent.mouseLocation
        var origin = NSPoint(x: p.x - size.width / 2 + offset.x, y: p.y - size.height / 2 + offset.y)
        if let vf = mouseScreen?.visibleFrame {
            origin.x = min(max(origin.x, vf.minX + 8), vf.maxX - size.width - 8)
            origin.y = min(max(origin.y, vf.minY + 8), vf.maxY - size.height - 8)
        }
        return NSRect(origin: origin, size: size)
    }

    /// A standard titled window hosting a SwiftUI view.
    static func makeWindow<V: View>(title: String, size: NSSize, content: V) -> NSWindow {
        let w = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                         styleMask: [.titled, .closable, .fullSizeContentView],
                         backing: .buffered, defer: false)
        w.title = title
        w.appearance = darkGlass
        w.titlebarAppearsTransparent = true
        w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: content)
        w.setContentSize(size)
        w.center()
        return w
    }
}

extension View {
    /// Rounded material card.
    func kqCard(cornerRadius: CGFloat = KQTheme.corner) -> some View {
        background(ZStack {
                VisualEffectBackground(material: .hudWindow)
                KQTheme.surfaceTint.opacity(0.45)   // violet dark-glass wash over the material
            })
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
    }
}
