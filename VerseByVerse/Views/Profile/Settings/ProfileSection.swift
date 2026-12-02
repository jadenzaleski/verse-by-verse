//
//  ProfileSection.swift
//  VerseByVerse
//

import SwiftUI

/// Settings: name, avatar and appearance.
struct ProfileSection: View {
    @AppStorage(.displayName) private var displayName = ""

    /// Diameter of the Avatar and Appearance rows' trailing previews.
    private static let rowPreviewSize: CGFloat = 24

    var body: some View {
        section
    }

    private var section: some View {
        Section {
            HStack {
                Label("Name", image: "lucide.id.card")
                Spacer()
                TextField("What should we call you?", text: $displayName)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .textInputAutocapitalization(.words)
            }

            NavigationLink {
                AvatarPickerView()
            } label: {
                HStack {
                    Label("Avatar", image: "lucide.paintbrush")
                    Spacer()
                    AvatarView(size: Self.rowPreviewSize, showsInitials: false)
                }
            }

            NavigationLink {
                AppearanceView()
            } label: {
                HStack {
                    Label("Appearance", image: "lucide.palette")
                    Spacer()
                    Circle()
                        .fill(Color.appAccent)
                        .frame(width: Self.rowPreviewSize, height: Self.rowPreviewSize)
                        .accessibilityHidden(true)
                }
            }
        } header: {
            Text("PROFILE")
                .font(Font.app(.footnote, weight: .semibold))
        }
    }
}
