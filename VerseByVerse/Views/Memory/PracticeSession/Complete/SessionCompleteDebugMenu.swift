//
//  SessionCompleteDebugMenu.swift
//  VerseByVerse
//

#if DEBUG
    import SwiftUI

    /// Debug builds only: replay the completion entrance with the real score, or
    /// as a given percentage, to see how each one looks and feels without having
    /// to earn it.
    struct SessionCompleteDebugMenu: View {
        /// Replays the entrance; nil means the real score.
        let replay: (_ preset: Int?) -> Void

        var body: some View {
            Menu {
                Button {
                    replay(nil)
                } label: {
                    Label("Replay animation", image: "lucide.star")
                }
                Divider()
                ForEach([25, 50, 75, 90, 95, 99, 100], id: \.self) { percent in
                    Button("Replay as \(percent)%") {
                        replay(percent)
                    }
                }
            } label: {
                Image(systemName: "ladybug")
                    .padding(AppSpacing.md)
            }
            .padding(.trailing, AppSpacing.sm)
        }
    }
#endif
