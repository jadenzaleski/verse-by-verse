//
//  ShareRow.swift
//  VerseByVerse
//

import SwiftUI

/// A row that prepares something, then opens the share sheet. The spinner
/// on the right shows from the tap until the sheet is on screen, because
/// the system share sheet can take a couple of seconds to start (longer
/// the first time after a launch).
struct ShareRow: View {
    let title: String
    let image: String
    let isBusy: Bool
    let hint: String
    let action: () async -> Void

    init(
        _ title: String,
        image: String,
        isBusy: Bool,
        hint: String,
        action: @escaping () async -> Void,
    ) {
        self.title = title
        self.image = image
        self.isBusy = isBusy
        self.hint = hint
        self.action = action
    }

    var body: some View {
        Button {
            Task { await action() }
        } label: {
            HStack {
                Label(title, image: image)
                Spacer()
                if isBusy {
                    ProgressView()
                        .accessibilityLabel("Preparing")
                }
            }
        }
        .disabled(isBusy)
        .accessibilityHint(hint)
    }
}
