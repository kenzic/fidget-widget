import Foundation

typealias Vector = SIMD2<Double>

extension Vector {
    var length: Double { hypot(x, y) }

    func limited(to maximum: Double) -> Vector {
        length > maximum ? self * (maximum / length) : self
    }

    func angle(to other: Vector) -> Double {
        atan2(x * other.y - y * other.x, x * other.x + y * other.y)
    }
}

enum Material: String, CaseIterable {
    case steel = "Steel", rubber = "Rubber", glass = "Glass"

    var rebound: Double {
        switch self {
        case .steel: return 0.53
        case .rubber: return 0.88
        case .glass: return 0.71
        }
    }

    var drag: Double {
        switch self {
        case .steel: return 0.58
        case .rubber: return 0.82
        case .glass: return 0.44
        }
    }
}

struct Ball {
    // Tray interior half-extents minus the radius of the ball, in scene points.
    static let limit = Vector(111, 134)
    var position = Vector(-28, 48)
    var velocity = Vector(182, -124)

    mutating func hold(_ point: Vector) {
        position = point.clamped(lowerBound: -Self.limit, upperBound: Self.limit)
        velocity = .zero
    }

    static func acceleration(gravity: Vector, shake: Vector) -> Vector {
        (gravity * 1580 - shake.limited(to: 2) * 2350).limited(to: 5100)
    }

    /// Returns only the strongest new contact during this frame. Substeps keep
    /// impacts stable on slower displays and avoid tunneling on fast throws.
    mutating func advance(_ dt: Double, acceleration: Vector, material: Material) -> Double {
        var remaining = min(0.06, dt)
        var impact = 0.0
        while remaining > 0 {
            let step = min(remaining, 1.0 / 180)
            remaining -= step
            velocity = ((velocity + acceleration * step) * exp(-material.drag * step)).limited(to: 2200)
            position += velocity * step
            for i in 0..<2 where abs(position[i]) >= Self.limit[i] {
                let side = position[i].sign == .minus ? -1.0 : 1.0
                position[i] = side * Self.limit[i]
                let speed = velocity[i] * side
                guard speed > 0 else { continue }
                velocity[i] = speed > 52 ? -velocity[i] * material.rebound : 0
                if speed > 82 { impact = max(impact, speed) }
            }
        }
        return impact
    }
}

struct Rotor {
    var angle = 0.0
    var speed = 0.0
    var detents = false

    var sector: Int {
        Int((angle / (.pi / (detents ? 24 : 1.5))).rounded())
    }

    mutating func turn(_ radians: Double, duration: Double) {
        angle += radians
        let instant = radians / max(0.005, duration)
        speed = min(42, max(-42, speed * 0.32 + instant * 0.68))
    }

    mutating func advance(_ dt: Double) {
        if detents && abs(speed) < 0.8 {
            let target = Double(sector) * .pi / 24
            angle += (target - angle) * (1 - exp(-32 * dt))
            if abs(target - angle) < 0.001 { angle = target }
            speed = 0
            return
        }
        let decay = detents ? 11.0 : 0.41
        let resistance = detents ? 8.0 : 0.64
        let next = max(0, (abs(speed) + resistance / decay) * exp(-decay * dt) - resistance / decay)
        let signed = speed < 0 ? -next : next
        angle += (speed + signed) * 0.5 * dt
        speed = signed
    }
}

struct BubbleSheet {
    static let columns = 5
    static let count = 30
    var popped = Set<Int>()
    var empty: Bool { popped.count == Self.count }

    static func center(_ index: Int) -> Vector {
        Vector(Double(index % columns - 2) * 60, 150 - Double(index / columns) * 60)
    }

    // Test the entire segment so a fast swipe never skips a bubble between samples.
    mutating func sweep(from a: Vector, to b: Vector) -> [Int] {
        let v = b - a
        let lengthSquared = max(v.x * v.x + v.y * v.y, 0.0001)
        var hits: [Int] = []
        for i in 0..<Self.count where !popped.contains(i) {
            let delta = Self.center(i) - a
            let t = min(1, max(0, (v.x * delta.x + v.y * delta.y) / lengthSquared))
            if (delta - t * v).length < 29.5 {
                popped.insert(i)
                hits.append(i)
            }
        }
        return hits
    }
}
