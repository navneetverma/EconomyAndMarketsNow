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
}
