//
//  SplashView.swift
//  Main
//
//  Created by Navneet Verma on 12/18/26.
//

import SwiftUI

/// The launch artwork with a live spinner, shown while the app gets ready.
struct SplashView: View {
    /// Point size the artwork was designed at; used to place the spinner over the drawn one.
    private static let artworkSize = CGSize(width: 390, height: 844)
    /// Center of the static spinner drawn in the artwork, in artwork points.
    private static let spinnerCenter = CGPoint(x: 195, y: 777)
    /// The artwork's background color, used to hide the static spinner under the live one.
    private static let artworkBackground = Color(red: 242 / 255, green: 242 / 255, blue: 247 / 255)

    var body: some View {
        Image("SplashScreen", bundle: .module)
            .resizable()
            .scaledToFill()
            .overlay {
                // The overlay matches the scaled image, so the spinner tracks the artwork on every screen size.
                GeometryReader { proxy in
                    let scale = proxy.size.width / Self.artworkSize.width
                    ZStack {
                        Circle()
                            .fill(Self.artworkBackground)
                            .frame(width: 44 * scale, height: 44 * scale)
                        ProgressView()
                            .controlSize(.large)
                            .accessibilityLabel("Loading")
                    }
                    .position(x: Self.spinnerCenter.x * scale, y: Self.spinnerCenter.y * scale)
                }
            }
            .ignoresSafeArea()
            .background(Self.artworkBackground)
            // The artwork is light-only, so keep the spinner's light appearance in Dark Mode.
            .environment(\.colorScheme, .light)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Economy & Markets Now. Loading")
    }
}

#Preview {
    SplashView()
}
