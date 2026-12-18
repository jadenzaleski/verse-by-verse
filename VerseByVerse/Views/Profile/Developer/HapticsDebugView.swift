//
//  HapticsDebugView.swift
//  VerseByVerse
//

#if DEBUG
    import SwiftUI

    /// A debug list to feel every haptic: the app's own, Apple's presets, and the
    /// custom Core Haptics ones, with sliders where a haptic takes a strength or
    /// length. Follows the Haptics setting, like the app does.
    struct HapticsDebugView: View {
        /// What the next play fires. SwiftUI has no "play now", so a row sets this
        /// and bumps `playCount`, which the one `.sensoryFeedback` below reacts to.
        @State private var feedback: SensoryFeedback?
        @State private var playCount = 0

        @State private var popIntensity = 0.7
        @State private var impactIntensity = 1.0
        @State private var rumbleSeconds = 1.5
        @State private var tapIntensity = 1.0
        @State private var tapSharpness = 1.0

        private let weights: [(name: String, weight: SensoryFeedback.Weight)] = [
            ("Light", .light), ("Medium", .medium), ("Heavy", .heavy),
        ]
        private let flexibilities: [(name: String, flexibility: SensoryFeedback.Flexibility)] = [
            ("Rigid", .rigid), ("Solid", .solid), ("Soft", .soft),
        ]

        var body: some View {
            List {
                appSection
                notificationSection
                impactSection
                selectionSection
                customSection
            }
            .navigationTitle("Haptics")
            .sensoryFeedback(trigger: playCount) { _, _ in
                HapticsPreference.isEnabled() ? feedback : nil
            }
        }

        // MARK: - Sections

        private var appSection: some View {
            Section {
                row("Streak day pop") { .impact(flexibility: .rigid, intensity: popIntensity) }
                slider("Pop intensity", value: $popIntensity)
                row("Streak digit tick", .impact(weight: .light, intensity: 0.3))
                row("Star formed", .impact(flexibility: .soft))
            } header: {
                Text("App")
            } footer: {
                Text("What the app plays today. Honors the Haptics setting.")
            }
        }

        private var notificationSection: some View {
            Section("Apple: Notification") {
                row("Success", .success)
                row("Warning", .warning)
                row("Error", .error)
            }
        }

        private var impactSection: some View {
            Section("Apple: Impact") {
                slider("Intensity", value: $impactIntensity)
                ForEach(weights, id: \.name) { item in
                    row("\(item.name) weight") { .impact(weight: item.weight, intensity: impactIntensity) }
                }
                ForEach(flexibilities, id: \.name) { item in
                    row("\(item.name) flexibility") { .impact(flexibility: item.flexibility, intensity: impactIntensity) }
                }
            }
        }

        private var selectionSection: some View {
            Section("Apple: Selection and state") {
                row("Selection", .selection)
                row("Increase", .increase)
                row("Decrease", .decrease)
                row("Start", .start)
                row("Stop", .stop)
                row("Alignment", .alignment)
                row("Level change", .levelChange)
                row("Path complete", .pathComplete)
            }
        }

        private var customSection: some View {
            Section {
                slider("Rumble length (s)", value: $rumbleSeconds, range: 0.5 ... 4)
                Button("Ring fill: rumble, then tap") {
                    Task {
                        await SessionCompleteHaptics.prepare()
                        SessionCompleteHaptics.playFill(duration: rumbleSeconds)
                    }
                }
                Button("Ring landing tap") {
                    Task {
                        await SessionCompleteHaptics.prepare()
                        SessionCompleteHaptics.playTap()
                    }
                }
                slider("Tap intensity", value: $tapIntensity)
                slider("Tap sharpness", value: $tapSharpness)
                Button("Custom tap") {
                    Task {
                        await HapticEngine.shared.prepare()
                        HapticEngine.shared.play(events: [
                            .tap(intensity: Float(tapIntensity), sharpness: Float(tapSharpness)),
                        ])
                    }
                }
            } header: {
                Text("Custom (Core Haptics)")
            } footer: {
                Text("Silent without haptic hardware (the Simulator) or with the Haptics setting off.")
            }
        }

        // MARK: - Rows

        private func row(_ title: String, _ haptic: SensoryFeedback) -> some View {
            row(title) { haptic }
        }

        /// A row whose haptic is read when tapped, so it picks up slider values.
        private func row(_ title: String, haptic: @escaping () -> SensoryFeedback) -> some View {
            Button(title) {
                feedback = haptic()
                playCount += 1
            }
        }

        private func slider(
            _ title: String,
            value: Binding<Double>,
            range: ClosedRange<Double> = 0 ... 1,
        ) -> some View {
            VStack(alignment: .leading) {
                LabeledContent(title, value: value.wrappedValue.formatted(.number.precision(.fractionLength(2))))
                Slider(value: value, in: range)
            }
        }
    }

    #Preview {
        NavigationStack { HapticsDebugView() }
            .environment(\.font, .app())
    }
#endif
