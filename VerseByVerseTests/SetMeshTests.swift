//
//  SetMeshTests.swift
//  VerseByVerseTests
//

import SwiftUI
import Testing
@testable import VerseByVerse

/// The mesh is random per seed but must never fold: rows and columns keep
/// their order, edges stay on the boundary, and the same seed draws the same mesh.
@MainActor
struct SetMeshTests {
    private nonisolated static let seeds = Array(0 ..< 500) + [99999, -1, .max, .min]

    @Test func `same seed gives the same mesh`() {
        #expect(SetMesh.positions(seed: 42) == SetMesh.positions(seed: 42))
    }

    @Test func `middle points move independently`() {
        let points = SetMesh.positions(seed: 42)
        let middles: [Float] = [points[1].x, points[3].y, points[4].x, points[4].y, points[5].y, points[7].x]
        #expect(Set(middles).count == middles.count)
    }

    @Test func `different seeds give different meshes`() {
        let distinct = Set((1 ... 50).map { SetMesh.positions(seed: $0).map(\.x) })
        #expect(distinct.count == 50)
    }

    @Test(arguments: seeds)
    func `positions stay on the grid`(seed: Int) {
        let points = SetMesh.positions(seed: seed)
        let low = 0.5 - SetMesh.jitter, high = 0.5 + SetMesh.jitter
        #expect(points[0] == [0, 0] && points[2] == [1, 0] && points[6] == [0, 1] && points[8] == [1, 1])
        #expect(points[1].y == 0 && points[7].y == 1 && points[3].x == 0 && points[5].x == 1)
        for value in [points[1].x, points[3].y, points[4].x, points[4].y, points[5].y, points[7].x] {
            #expect((low ... high).contains(value))
        }
    }

    /// Along each row x never goes backwards (leading ≤ position ≤ trailing,
    /// and each patch's handles stay inside its span); likewise y down each column.
    @Test(arguments: seeds)
    func `handles never fold the mesh`(seed: Int) {
        let points = SetMesh.bezierPoints(seed: seed)
        for row in 0 ..< 3 {
            for col in 0 ..< 3 {
                let point = points[row * 3 + col]
                #expect(point.leadingControlPoint.x <= point.position.x)
                #expect(point.position.x <= point.trailingControlPoint.x)
                #expect(point.topControlPoint.y <= point.position.y)
                #expect(point.position.y <= point.bottomControlPoint.y)
                if col < 2 {
                    let next = points[row * 3 + col + 1]
                    #expect(point.trailingControlPoint.x <= next.leadingControlPoint.x)
                }
                if row < 2 {
                    let below = points[(row + 1) * 3 + col]
                    #expect(point.bottomControlPoint.y <= below.topControlPoint.y)
                }
            }
        }
    }

    @Test(arguments: seeds)
    func `everything stays inside the unit square`(seed: Int) {
        for point in SetMesh.bezierPoints(seed: seed) {
            for control in [
                point.position, point.leadingControlPoint, point.trailingControlPoint,
                point.topControlPoint, point.bottomControlPoint,
            ] {
                #expect(control.x >= 0 && control.x <= 1 && control.y >= 0 && control.y <= 1)
            }
        }
    }

    /// Outer rows and columns stay flat on the boundary.
    @Test(arguments: seeds)
    func `edges stay on the boundary`(seed: Int) {
        let points = SetMesh.bezierPoints(seed: seed)
        for col in 0 ..< 3 {
            #expect(points[col].trailingControlPoint.y == 0 && points[col].leadingControlPoint.y == 0)
            #expect(points[6 + col].trailingControlPoint.y == 1 && points[6 + col].leadingControlPoint.y == 1)
        }
        for row in 0 ..< 3 {
            #expect(points[row * 3].topControlPoint.x == 0 && points[row * 3].bottomControlPoint.x == 0)
            #expect(points[row * 3 + 2].topControlPoint.x == 1 && points[row * 3 + 2].bottomControlPoint.x == 1)
        }
    }
}
