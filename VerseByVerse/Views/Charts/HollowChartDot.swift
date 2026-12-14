//
//  HollowChartDot.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 12/13/26.
//

import SwiftUI

/// A chart point drawn as a ring whose centre is genuinely see-through, so the line behind
/// it doesn't show and the card behind the chart does, whatever it looks like (glass, light
/// or dark). Filling the centre with a background colour can't match a translucent card.
///
/// The centre is knocked out with `destinationOut`, which only erases within the nearest
/// compositing group, so **the `Chart` using this must have `.compositingGroup()`**.
struct HollowChartDot: View {
    let color: Color
    var diameter: CGFloat = 10
    var lineWidth: CGFloat = 2.5
    /// Fills the ring in, for a selected point.
    var isFilled = false

    var body: some View {
        ZStack {
            Circle()
                .fill(.black)
                .blendMode(.destinationOut)
            if isFilled {
                Circle().fill(color)
            } else {
                Circle().strokeBorder(color, lineWidth: lineWidth)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}
