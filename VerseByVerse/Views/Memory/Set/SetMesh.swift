//
//  SetMesh.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 6/19/26.
//

import SwiftUI

/// A seeded 3×3 mesh-gradient cover. `colorShuffleSeed` orders the palette;
/// `positionSeed` shapes the mesh (see `bezierPoints(positions:)`).
struct SetMesh: View {
    let colorPallette: MeshPalette
    let colorShuffleSeed: Int
    let positionSeed: Int

    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            bezierPoints: Self.bezierPoints(seed: positionSeed),
            colors: shuffledColors(from: colorPallette),
        )
    }

    private func shuffledColors(from palette: MeshPalette) -> [Color] {
        var generator = SeededGenerator(seed: colorShuffleSeed)
        var colors = palette.colors

        colors.shuffle(using: &generator)
        return colors
    }
}

// MARK: - Geometry

extension SetMesh {
    /// How far a middle point may move from the grid's centre line, in unit
    /// coordinates. Below 0.5, every middle point stays strictly inside the
    /// mesh, so rows and columns keep their order.
    static let jitter: Float = 0.25

    /// The nine grid positions, row by row:
    /// ```
    /// | 0 1 2 |
    /// | 3 4 5 |
    /// | 6 7 8 |
    /// ```
    /// Corners are fixed; edge midpoints slide along their edge; the centre
    /// moves in both axes. Each coordinate is an independent draw.
    static func positions(seed: Int) -> [SIMD2<Float>] {
        positions(middles: middles(seed: seed))
    }

    /// The six free coordinates, in draw order: top x, left y, centre x,
    /// centre y, right y, bottom x.
    static func middles(seed: Int) -> [Float] {
        var generator = SeededGenerator(seed: seed)
        return (0 ..< 6).map { _ in
            Float.random(in: (0.5 - jitter) ... (0.5 + jitter), using: &generator)
        }
    }

    static func positions(middles: [Float]) -> [SIMD2<Float>] {
        let top = middles[0], left = middles[1]
        let center = SIMD2(middles[2], middles[3])
        let right = middles[4], bottom = middles[5]
        return [
            [0, 0], [top, 0], [1, 0],
            [0, left], center, [1, right],
            [0, 1], [bottom, 1], [1, 1],
        ]
    }

    /// Smooth, fold-free Bézier points for a set of `positions`.
    ///
    /// Handles aren't drawn at random: each is a third of a Catmull-Rom
    /// tangent along its row or column (one-sided at the mesh's outer edge),
    /// so neighbouring patches share a tangent and an edge row or column stays
    /// on the boundary. With middle points kept within `jitter` of the centre,
    /// every curve stays monotonic along its row or column.
    static func bezierPoints(seed: Int) -> [MeshGradient.BezierPoint] {
        bezierPoints(positions: positions(seed: seed))
    }

    static func bezierPoints(positions points: [SIMD2<Float>]) -> [MeshGradient.BezierPoint] {
        func point(_ row: Int, _ col: Int) -> SIMD2<Float> {
            points[row * 3 + col]
        }

        return (0 ..< 3).flatMap { row in
            (0 ..< 3).map { col in
                let position = point(row, col)
                let horizontal = tangent(
                    previous: col > 0 ? point(row, col - 1) : nil,
                    current: position,
                    next: col < 2 ? point(row, col + 1) : nil,
                )
                let vertical = tangent(
                    previous: row > 0 ? point(row - 1, col) : nil,
                    current: position,
                    next: row < 2 ? point(row + 1, col) : nil,
                )
                return MeshGradient.BezierPoint(
                    position: position,
                    leadingControlPoint: col > 0 ? position - horizontal / 3 : position,
                    topControlPoint: row > 0 ? position - vertical / 3 : position,
                    trailingControlPoint: col < 2 ? position + horizontal / 3 : position,
                    bottomControlPoint: row < 2 ? position + vertical / 3 : position,
                )
            }
        }
    }

    /// Catmull-Rom tangent; one-sided when a neighbour is missing.
    private static func tangent(
        previous: SIMD2<Float>?,
        current: SIMD2<Float>,
        next: SIMD2<Float>?,
    ) -> SIMD2<Float> {
        switch (previous, next) {
        case let (previous?, next?): (next - previous) / 2
        case let (nil, next?): next - current
        case let (previous?, nil): current - previous
        case (nil, nil): .zero
        }
    }
}

#Preview {
    SetMesh(colorPallette: .forest, colorShuffleSeed: 1, positionSeed: 1)
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
}
