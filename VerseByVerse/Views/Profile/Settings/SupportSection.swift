//
//  SupportSection.swift
//  VerseByVerse
//

import SwiftUI

/// Settings: contact support and share diagnostics.
struct SupportSection: View {
    private let log = AppLog.category("SettingsView")

    @Environment(\.openURL) private var openURL

    @State private var showMailUnavailable = false
    @State private var isSharingDiagnostics = false
    @State private var showDiagnosticsFailed = false

    var body: some View {
        section
            .alert("Couldn't Share Diagnostics", isPresented: $showDiagnosticsFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The log file couldn't be prepared. Please try again.")
            }
            .alert("Mail Not Available", isPresented: $showMailUnavailable) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("No mail account is set up on this device. You can reach us at \(AppLinks.supportEmail).")
            }
    }

    private var section: some View {
        Section {
            Button {
                contactSupport()
            } label: {
                Label("Contact Support", image: "lucide.mail")
            }
            .accessibilityHint("Opens a new email to the developer")

            ShareRow(
                "Share Diagnostics",
                image: "lucide.file.text",
                isBusy: isSharingDiagnostics,
                hint: "Shares a log file you can attach to a support email",
                action: shareDiagnostics,
            )
        } header: {
            Text("SUPPORT")
                .font(Font.app(.footnote, weight: .semibold))
        } footer: {
            Text("""
            Contact Support opens an email with your app version and iOS version filled in. \
            Diagnostics is a log of what the app did. \
            This contains no personal information, \
            and nothing is sent anywhere until you share it.
            """)
            .font(.app(.caption2))
        }
    }

    /// Opens a pre-filled support email, falling back to an alert that shows
    /// the address when the device has no mail client to handle `mailto:`.
    private func contactSupport() {
        guard let url = AppLinks.supportMailto() else {
            log.error("Could not build support mailto URL")
            showMailUnavailable = true
            return
        }
        openURL(url) { accepted in
            if !accepted {
                log.info("No handler for mailto: — showing address instead")
                showMailUnavailable = true
            }
        }
    }

    /// Writes the log file off the main actor, then presents the share sheet.
    private func shareDiagnostics() async {
        isSharingDiagnostics = true
        // Let the spinner render before any heavy work or presentation.
        try? await Task.sleep(for: .milliseconds(50))
        let url = await Task.detached(priority: .userInitiated) {
            LoggingService.shared.exportLogs()
        }.value
        guard let url else {
            log.error("Could not write the diagnostics file")
            isSharingDiagnostics = false
            showDiagnosticsFailed = true
            return
        }
        ShareSheet.present(url) { isSharingDiagnostics = false }
    }
}
