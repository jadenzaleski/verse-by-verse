//
//  PassageKeyboardBar.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 7/4/26.
//

import SwiftUI

struct PassageKeyboardBar: View {
    let namespace: Namespace.ID
    let limits: (min: Int, max: Int)
    let isRefValid: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onSetValue: (Int) -> Void
    let onDone: () -> Void

    /// Height shared by every control in the bar (and the width of the round
    /// ones), so icons and numbers line up. Grows with Dynamic Type.
    @ScaledMetric(relativeTo: .title2) private var controlSize: CGFloat = 50

    /// One font for every glyph and number in the bar.
    private let glyphFont = Font.app(.body)

    /// The longer of the two numbers, used to give both number buttons the same width.
    private var widestNumber: String {
        [limits.min, limits.max].map(String.init).max { $0.count < $1.count } ?? ""
    }

    /// A number label that always reserves the width of the widest number,
    /// so "1 | 31" renders as two equal halves.
    private func numberLabel(_ value: Int) -> some View {
        ZStack {
            Text(widestNumber)
                .hidden()
                .accessibilityHidden(true)
            Text("\(value)")
        }
        .font(glyphFont)
        .monospacedDigit()
    }

    var body: some View {
        HStack {
            GlassEffectContainer {
                HStack {
                    Button {
                        onPrevious()
                    } label: {
                        Image("lucide.chevron.left")
                            .font(glyphFont)
                            .frame(width: controlSize, height: controlSize)
                            .glassEffect(.regular.interactive())
                            .glassEffectUnion(id: 1, namespace: namespace)
                    }

                    Button {
                        onNext()
                    } label: {
                        Image("lucide.chevron.left")
                            .rotationEffect(.degrees(180))
                            .font(glyphFont)
                            .frame(width: controlSize, height: controlSize)
                            .glassEffect(.regular.interactive())
                            .glassEffectUnion(id: 1, namespace: namespace)
                    }
                }
            }

            Spacer()

            GlassEffectContainer {
                HStack {
                    Button {
                        onSetValue(limits.min)
                    } label: {
                        numberLabel(limits.min)
                            .padding(.horizontal)
                            .padding(.leading, AppSpacing.md)
                            .frame(minWidth: controlSize, minHeight: controlSize)
                            .glassEffect(.regular.interactive())
                            .glassEffectUnion(id: 2, namespace: namespace)
                    }

                    Divider()
                        .frame(width: 1, height: controlSize * 0.4)
                        .overlay(.separator)
                        .glassEffect()
                        .glassEffectUnion(id: 2, namespace: namespace)

                    Button {
                        onSetValue(limits.max)
                    } label: {
                        numberLabel(limits.max)
                            .padding(.horizontal)
                            .padding(.trailing, AppSpacing.md)
                            .frame(minWidth: controlSize, minHeight: controlSize)
                            .glassEffect(.regular.interactive())
                            .glassEffectUnion(id: 2, namespace: namespace)
                    }
                }
            }

            Button {
                withAnimation {
                    onDone()
                }
            } label: {
                Image("lucide.check")
                    .font(glyphFont)
                    .foregroundStyle(.windowBackground)
                    .frame(width: controlSize, height: controlSize)
                    .glassEffect(.regular.tint(isRefValid ? .green : Color(.systemGray4)).interactive())
            }
            .disabled(!isRefValid)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .padding(.horizontal)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Supplies the `Namespace` the bar needs for its glass unions.
private struct PassageKeyboardBarPreview: View {
    @Namespace private var namespace
    let limits: (min: Int, max: Int)
    let isRefValid: Bool

    var body: some View {
        VStack {
            Spacer()
            PassageKeyboardBar(
                namespace: namespace,
                limits: limits,
                isRefValid: isRefValid,
                onPrevious: {},
                onNext: {},
                onSetValue: { _ in },
                onDone: {},
            )
        }
        .background(Color(.systemGroupedBackground))
    }
}

#Preview("Valid reference") {
    PassageKeyboardBarPreview(limits: (min: 1, max: 31), isRefValid: true)
}

#Preview("Invalid reference") {
    PassageKeyboardBarPreview(limits: (min: 1, max: 31), isRefValid: false)
}

#Preview("Large numbers, dark") {
    PassageKeyboardBarPreview(limits: (min: 1, max: 150), isRefValid: true)
        .preferredColorScheme(.dark)
}
