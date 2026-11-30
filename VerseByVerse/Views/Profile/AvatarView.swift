//
//  AvatarView.swift
//  VerseByVerse
//

import SwiftUI

/// The profile avatar: the user's chosen `MeshTheme`, drawn with `SetMesh` in
/// a circle, with their initials on top. The theme picks the palette; two
/// per-install seeds (see `AvatarSeeds`) make the arrangement the user's own.
struct AvatarView: View {
    var size: CGFloat = 150
    var showsInitials = true

    @AppStorage(.displayName) private var displayName = ""
    @AppStorage(.avatarTheme) private var theme: MeshTheme = .ocean
    @AppStorage(.avatarPositionSeed) private var positionSeed = 0
    @AppStorage(.avatarColorSeed) private var colorSeed = 0

    var body: some View {
        SetMesh(colorPallette: theme.palette, colorShuffleSeed: colorSeed, positionSeed: positionSeed)
            .frame(width: size, height: size)
            .overlay {
                if showsInitials, !displayName.isEmpty {
                    Text(Self.initials(of: displayName))
                        .font(.app(size: size / 3, weight: .black))
                        .foregroundStyle(.ultraThinMaterial)
                }
            }
            .clipShape(Circle())
            .accessibilityHidden(true)
    }

    /// First letters of up to two words of the name.
    static func initials(of name: String) -> String {
        let words = name.split(separator: " ").prefix(2)
        let letters = words.compactMap(\.first).map(String.init).joined().uppercased()
        return letters.isEmpty ? "•" : letters
    }
}

/// The avatar's two mesh seeds, random per install and kept in `UserDefaults`.
enum AvatarSeeds {
    /// Gives each seed a random value the first time; later calls keep it.
    /// Runs at launch, before any avatar is drawn.
    static func ensure(in defaults: UserDefaults = .standard) {
        for key in [StorageKeys.avatarPositionSeed, .avatarColorSeed]
            where defaults.object(forKey: key.rawValue) == nil
        {
            defaults.set(randomSeed(), forKey: key.rawValue)
        }
    }

    static func randomSeed() -> Int {
        Int.random(in: 1 ... 99999)
    }
}

/// Theme grid for the avatar, with a Shuffle button that re-rolls the seeds.
struct AvatarPickerView: View {
    @AppStorage(.avatarTheme) private var theme: MeshTheme = .ocean
    @AppStorage(.avatarPositionSeed) private var positionSeed = 0
    @AppStorage(.avatarColorSeed) private var colorSeed = 0

    var body: some View {
        SetThemePickerView(
            selectedTheme: $theme,
            positionSeed: positionSeed,
            colorSeed: colorSeed,
            title: "Avatar",
            tileShape: AnyShape(Circle()),
        ) {
            positionSeed = AvatarSeeds.randomSeed()
            colorSeed = AvatarSeeds.randomSeed()
        }
    }
}

#Preview {
    NavigationStack {
        AvatarPickerView()
    }
    .environment(\.font, .app())
}
