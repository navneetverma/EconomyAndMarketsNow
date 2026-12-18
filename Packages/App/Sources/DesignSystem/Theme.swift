//
//  Theme.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/5/26.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension ShapeStyle where Self == Color {
    /// Supporting text such as company names, captions and row values.
    ///
    /// The system `.secondary` style is translucent, which looks hazy over grouped
    /// backgrounds. This is an opaque gray with stronger contrast that adapts to
    /// light and dark appearance.
    public static var detailText: Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(white: 0.74, alpha: 1)
                : UIColor(white: 0.36, alpha: 1)
        })
        #elseif canImport(AppKit)
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(white: 0.74, alpha: 1)
                : NSColor(white: 0.36, alpha: 1)
        })
        #else
        Color.secondary
        #endif
    }
}

/// Spacing scale used across the app.
public enum Spacing {
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xLarge: CGFloat = 24
}

/// Semantic colors for market movements.
public enum MarketColor {
    public static let up = Color.green
    public static let down = Color.red
    public static let flat = Color.detailText

    /// Picks the color for a signed change.
    public static func forChange(_ value: Double) -> Color {
        if value > 0 { up } else if value < 0 { down } else { flat }
    }

    // Fills for solid badges with white text. The system green/red are too light for white text
    // (about 2.2:1 and 3.5:1); these meet WCAG 1.4.3's 4.5:1 in light and dark appearance.

    /// Gain fill, #1E7A34: 5.4:1 with white text.
    public static let upFill = Color(red: 30 / 255, green: 122 / 255, blue: 52 / 255)
    /// Loss fill, #C4281C: 5.7:1 with white text.
    public static let downFill = Color(red: 196 / 255, green: 40 / 255, blue: 28 / 255)
    /// No-change / unknown fill, #6B6B70: 5.3:1 with white text.
    public static let flatFill = Color(red: 107 / 255, green: 107 / 255, blue: 112 / 255)

    /// Picks the solid fill for a signed change.
    public static func fillForChange(_ value: Double?) -> Color {
        guard let value else { return flatFill }
        if value > 0 { return upFill } else if value < 0 { return downFill } else { return flatFill }
    }
}
