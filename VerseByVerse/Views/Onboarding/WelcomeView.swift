//
//  WelcomeView.swift
//  VerseByVerse
//

import SwiftUI

/// One-time welcome sheet: what the app does, and an optional name for the
/// Home greeting and the avatar. Everything here is skippable; `ContentView`
/// marks it seen however it's dismissed.
struct WelcomeView: View {
    @AppStorage(.displayName) private var displayName = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                header

                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    feature(
                        image: "lucide.library",
                        title: "Build your library",
                        detail: "Add passages or single verses in the translation you read.",
                    )
                    feature(
                        image: "lucide.brain",
                        title: "Practice in short steps",
                        detail: "Say it aloud, then type the first letter of each word.",
                    )
                    feature(
                        image: "lucide.calendar.clock",
                        title: "Review at the right time",
                        detail: "Each verse comes back just before you'd forget it.",
                    )
                }

                nameField
            }
            .padding(.horizontal, AppSpacing.xxl)
            .padding(.top, AppSpacing.xxl * 2)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button("Continue") {
                displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                dismiss()
            }
            .buttonStyle(.primary)
            .padding(.horizontal, AppSpacing.xxl)
            .padding(.bottom, AppSpacing.lg)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Image("lucide.book.open.text")
                .font(.system(size: 56))
                .foregroundStyle(LinearGradient.appLogo)
                .shadow(color: .black.opacity(0.25), radius: 4, x: 2, y: 2)
                .accessibilityHidden(true)
            Text("Welcome to Verse by Verse")
                .font(.app(.largeTitle, weight: .bold))
            Text("Memorize Scripture, a few words at a time.")
                .font(.app(.body))
                .foregroundStyle(.secondary)
        }
    }

    private func feature(image: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: AppSpacing.lg) {
            Image(image)
                .font(.title2)
                .foregroundStyle(Color.appAccent)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(title)
                    .font(.app(.headline))
                Text(detail)
                    .font(.app(.subheadline))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("What should we call you?")
                .font(.app(.headline))
            TextField("Your name (optional)", text: $displayName)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .padding()
                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: AppRadius.md))
            Text("Change it anytime in Settings.")
                .font(.app(.caption))
                .foregroundStyle(.secondary)
            Link("Privacy Policy", destination: AppLinks.privacyPolicy)
                .font(.app(.caption))
                .padding(.top, AppSpacing.xs)
        }
    }
}

#Preview {
    Text("Home")
        .sheet(isPresented: .constant(true)) {
            WelcomeView()
        }
        .environment(\.font, .app())
}
