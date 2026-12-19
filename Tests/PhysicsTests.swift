import XCTest
@testable import FidgetEngine

final class PhysicsTests: XCTestCase {
    func testThrowAndSettleAgainstGravity() {
        for material in Material.allCases {
            var ball = Ball()
            ball.velocity = Vector(5500, -4000)
            var impacts = 0
            for frame in 0..<900 {
                let hit = ball.advance(1.0/60, acceleration: Vector(0, -1580), material: material)
                if hit > 0 { impacts += 1 }
                if frame > 800 { XCTAssertEqual(hit, 0) }
                XCTAssertLessThanOrEqual(abs(ball.position.x), Ball.limit.x)
                XCTAssertLessThanOrEqual(abs(ball.position.y), Ball.limit.y)
            }
            XCTAssertGreaterThan(impacts, 1)
            XCTAssertEqual(ball.position.y, -Ball.limit.y, accuracy: 0.1)
        }
    }

    func testMaterialAndMotion() {
        let results = Material.allCases.map { material -> Double in
            var ball = Ball(position: Ball.limit, velocity: Vector(800, 0))
            XCTAssertGreaterThan(ball.advance(0.01, acceleration: .zero, material: material), 700)
            return -ball.velocity.x
        }
        XCTAssertLessThan(results[0], results[2])
        XCTAssertLessThan(results[2], results[1])
        XCTAssertLessThan(Ball.acceleration(gravity: .zero, shake: Vector(1, 0)).x, 0)
    }

    func testSpinnerAndRatchet() {
        XCTAssertEqual(Vector(-1, 0.01).angle(to: Vector(-1, -0.01)), 0.02, accuracy: 0.0001)
        for detents in [true, false] {
            var rotor = Rotor(detents: detents)
            rotor.turn(-1, duration: 0.03)
            for _ in 0..<1200 { rotor.advance(1.0/60) }
            XCTAssertEqual(rotor.speed, 0)
            XCTAssertLessThan(rotor.angle, -1)
            if detents { XCTAssertEqual(rotor.angle, Double(rotor.sector) * .pi / 24) }
        }
    }

    func testRapidPopAndNoDoubleActivation() {
        var sheet = BubbleSheet()
        for row in 0..<6 {
            let start = BubbleSheet.center(row * 5)
            let end = BubbleSheet.center(row * 5 + 4)
            XCTAssertEqual(sheet.sweep(from: start, to: end).count, 5)
            XCTAssertTrue(sheet.sweep(from: end, to: start).isEmpty)
        }
        XCTAssertTrue(sheet.empty)
    }
}
