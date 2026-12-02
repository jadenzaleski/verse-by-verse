//
//  AboutSection.swift
//  VerseByVerse
//

import SwiftUI

/// Settings: version, links and acknowledgements.
struct AboutSection: View {
    var body: some View {
        section
    }

    private var section: some View {
        Section {
            Label {
                HStack(spacing: AppSpacing.sm) {
                    Text(AppFunctions.versionString() ?? "")
                    if let badge = AppFunctions.channel.badge {
                        Text(badge)
                            .font(.app(.caption2, weight: .semibold))
                            .padding(.horizontal, AppSpacing.sm)
                            .padding(.vertical, AppSpacing.xxs)
                            .background(Capsule().fill(AppFunctions.channel.badgeColor.opacity(0.15)))
                            .foregroundStyle(AppFunctions.channel.badgeColor)
                    }
                    if AppAttestClient.shared.isAttested {
                        Spacer()
                        Label("Secure connection", image: "lucide.lock")
                            .labelStyle(.iconOnly)
                            .opacity(0.5)
                    }
                }
            } icon: {
                Image("lucide.milestone")
            }

            Link(destination: AppLinks.website) {
                Label("Website", image: "lucide.globe")
            }
            .accessibilityHint("Opens versebyverse.jadenzaleski.com in your browser")

            Link(destination: AppLinks.privacyPolicy) {
                Label("Privacy Policy", image: "lucide.shield.lock")
            }
            .accessibilityHint("Opens the privacy policy in your browser")

            Link(destination: AppLinks.github) {
                Label {
                    Text("GitHub")
                } icon: {
                    Image("github")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
            }
            .accessibilityHint("Opens the GitHub repository in your browser")

            NavigationLink {
                AcknowledgementsView()
            } label: {
                Label("Acknowledgements", image: "lucide.file.text")
            }
        } header: {
            Text("ABOUT")
                .font(Font.app(.footnote, weight: .semibold))
        } footer: {
            Text("Verse by Verse keeps your passages and practice history on this device and in your iCloud.")
                .font(.app(.caption2))
        }
    }
}
