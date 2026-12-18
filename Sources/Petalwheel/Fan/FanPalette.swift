import AppKit
import SwiftUI

extension FanCategory {
    /// Category colour from the Purple Glow palette (light/dark dynamic): a cool analogous family
    /// (violet, indigo, magenta, fuchsia, periwinkle, blue periwinkle, lavender) so each category stays distinct.
    var color: NSColor {
        switch self {
        case .convert: return KQPalette.ember
        case .optimize: return KQPalette.leaf
        case .edit: return KQPalette.honey
        case .combine: return KQPalette.terracotta
        case .extract: return KQPalette.denim
        case .share: return KQPalette.lagoon
        case .favorites: return KQPalette.driftwood
        }
    }

    /// SwiftUI version of `color`.
    var swiftUIColor: Color { Color(nsColor: color) }

    /// The category colour as drawn on the fan, which is dark glass in both appearances.
    var fanColor: NSColor {
        switch self {
        case .convert: return KQPalette.Dark.ember
        case .optimize: return KQPalette.Dark.leaf
        case .edit: return KQPalette.Dark.honey
        case .combine: return KQPalette.Dark.terracotta
        case .extract: return KQPalette.Dark.denim
        case .share: return KQPalette.Dark.lagoon
        case .favorites: return KQPalette.Dark.driftwood
        }
    }
}
