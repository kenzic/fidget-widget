import SpriteKit
import CoreMotion

enum Toy: String, CaseIterable, Identifiable {
    case spin = "Spin", pop = "Pop", flick = "Flick", bounce = "Bounce", ratchet = "Ratchet", click = "Click"
    var id: Self { self }
    var title: String {
        switch self {
        case .spin: return "Spinner"
        case .pop: return "Bubble wrap"
        case .flick: return "Spring tabs"
        case .bounce: return "Bounce"
        case .ratchet: return "Ratchet"
        case .click: return "Keycaps"
        }
    }
    var hint: String {
        switch self {
        case .spin: return "Flick to spin, hold to stop"
        case .pop: return "Tap or swipe to pop"
        case .flick: return "Pull and release, or strum across"
        case .bounce: return "Tilt your phone or throw the ball"
        case .ratchet: return "Turn the dial in either direction"
        case .click: return "Press the keys or slide across"
        }
    }
}

private extension Vector {
    var point: CGPoint { CGPoint(x: x, y: y) }
}

private struct Contact {
    var point: Vector
    var time: Double
    var index: Int?
    var startY = 0.0
    var hubPush = false
}

final class PlayScene: SKScene, SKViewDelegate {
    let feedback = Feedback()
    private(set) var toy: Toy = .spin
    private let world = SKNode()
    private var parts: [SKSpriteNode] = []
    private let motion = CMMotionManager()
    private var contacts: [UITouch: Contact] = [:]
    private var lastFrame: TimeInterval?
    private var rotor = Rotor()
    private var sheet = BubbleSheet()
    private var ball = Ball()
    private var lastTick = -Double.infinity
    private var throwSpeed = Vector.zero
    private var active = false
    private var motionEnabled = true
    private var reduced = false
    private var material = Material.steel
    private let keyColors = [0,0,1, 5,3,0, 2,0,4]
    private let glyphs = ["sun.max.fill","moon.fill","heart.fill","cloud.fill","bolt.fill",
                          "sparkles","command","asterisk","music.note"]
    private let lengths = [149.0,176,199,185,157]
    private var nextAction = 0
    private var renderUntil = 0.0
    var canTilt: Bool { motionEnabled && motion.isDeviceMotionAvailable }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(world)
        setup()
    }

    required init?(coder: NSCoder) { fatalError("Programmatic scene") }

    override func didChangeSize(_ oldSize: CGSize) {
        wake()
        fit()
    }

    // Skip static frames without pausing touch delivery. Allow the longest
    // delayed animation (the refill wave) to finish after the final contact.
    private func wake() { renderUntil = CACurrentMediaTime() + 1.1 }

    func view(_ view: SKView, shouldRenderAtTime time: TimeInterval) -> Bool {
        if !active { return false }
        if !contacts.isEmpty || CACurrentMediaTime() < renderUntil { return true }
        if toy == .bounce { return canTilt || ball.velocity.length > 0.2 }
        if rotor.speed != 0 || world.hasActions() { return true }
        return parts.contains { $0.hasActions() }
    }

    private func fit() {
        world.position = CGPoint(x: size.width / 2, y: size.height / 2)
        let dimensions: (Double, Double)
        switch toy {
        case .spin: dimensions = (417, 410)
        case .pop, .bounce: dimensions = (380, 412)
        case .flick: dimensions = (378, 346)
        default: dimensions = (382, 369)
        }
        world.setScale(min(size.width / dimensions.0, size.height / dimensions.1))
    }

    func configure(toy choice: Toy, material kind: Material, active enabled: Bool,
                   sound: Bool, strength: Double, tilt: Bool, reduced: Bool) {
        let switched = choice != toy
        let changedBall = material != kind
        toy = choice
        material = kind
        self.reduced = reduced
        motionEnabled = tilt
        if switched { setup() }
        else if changedBall && toy == .bounce { parts[1].texture = SKTexture(imageNamed: kind.rawValue) }
        if !enabled && active {
            for (_, contact) in contacts { finish(contact, cancelled: true) }
            contacts.removeAll()
            lastFrame = nil
        }
        active = enabled
        wake()
        view?.isPaused = !enabled
        let wantsMotion = enabled && toy == .bounce && canTilt
        if wantsMotion && !motion.isDeviceMotionActive {
            motion.deviceMotionUpdateInterval = 1 / 100
            motion.startDeviceMotionUpdates()
        } else if !wantsMotion && motion.isDeviceMotionActive {
            motion.stopDeviceMotionUpdates()
        }
        feedback.configure(active: enabled, sound: sound, strength: strength)
    }

    @discardableResult
    private func sprite(_ image: String, _ width: Double, _ height: Double? = nil,
                        at point: Vector = .zero, opacity: Double = 1) -> SKSpriteNode {
        let node = SKSpriteNode(imageNamed: image)
        node.size = CGSize(width: width, height: height ?? width)
        node.position = point.point
        node.alpha = opacity
        world.addChild(node)
        return node
    }

    private func tray(_ name: String, _ height: Double) {
        sprite(name + "Shade", 374, height + 42, at: Vector(2,-10))
        sprite(name, 332, height)
    }

    private func setup() {
        world.removeAllActions()
        world.removeAllChildren()
        parts.removeAll()
        contacts.removeAll()
        rotor = Rotor(detents: toy == .ratchet)
        lastFrame = nil
        nextAction = 0
        fit()
        switch toy {
        case .spin:
            parts = [sprite("Shadow",400,at: Vector(3,-14),opacity: 0.28),
                     sprite("Near",400,at: Vector(1,-5),opacity: 0.24), sprite("Rotor",400)]
            sprite("Hub",144)
        case .ratchet:
            sprite("BallShade",448,at: Vector(2,-18))
            sprite("Plate",340)
            sprite("WheelShade",340)
            parts = [sprite("Wheel",284)]
        case .pop:
            tray("Film",398)
            sheet = BubbleSheet()
            for i in 0..<BubbleSheet.count {
                parts.append(sprite("Bubble",68,at: BubbleSheet.center(i)))
            }
        case .flick:
            tray("Bridge",304)
            for i in 0..<5 {
                let x = Double(i - 2) * 54
                let node = sprite("Tongue" + String(i),56,lengths[i],at: Vector(x,74))
                node.anchorPoint = CGPoint(x: 0.5, y: 1)
                parts.append(node)
            }
        case .bounce:
            tray("Court",384)
            ball = Ball()
            parts = [sprite("BallShade",90),sprite(material.rawValue,70)]
            drawBall()
        case .click:
            tray("Keyboard",332)
            for i in 0..<9 {
                let point = keyPoint(i)
                let key = sprite("Key" + String(keyColors[i]),99,at: point)
                let config = UIImage.SymbolConfiguration(pointSize: 52, weight: .bold)
                if let symbol = UIImage(systemName: glyphs[i], withConfiguration: config) {
                    let ink = UIColor(white: keyColors[i] == 2 ? 0.95 : 0.18, alpha: 1)
                    let icon = SKSpriteNode(texture: SKTexture(image: symbol.withTintColor(ink, renderingMode: .alwaysOriginal)))
                    let scale = 28 / max(icon.size.width, icon.size.height)
                    icon.setScale(scale)
                    icon.position.y = 7
                    key.addChild(icon)
                }
                parts.append(key)
            }
        }
    }

    private func keyPoint(_ i: Int) -> Vector { Vector(Double(i%3 - 1)*99,Double(1 - i/3)*99) }

    private func tick(from sector: Int) {
        let now = CACurrentMediaTime()
        guard rotor.sector != sector, now - lastTick > 0.028 else { return }
        lastTick = now
        if rotor.detents { feedback.play(.notch,0.68) }
        else { feedback.play(.bearing, min(0.39, abs(rotor.speed)*0.016)) }
    }

    private func drawBall() {
        parts[0].position = (ball.position + Vector(2,-6)).point
        parts[1].position = ball.position.point
    }

    override func update(_ currentTime: TimeInterval) {
        guard active else { return }
        let dt = min(1.0/20, max(0, currentTime - (lastFrame ?? currentTime)))
        lastFrame = currentTime
        switch toy {
        case .spin, .ratchet:
            if contacts.isEmpty {
                let sector = rotor.sector
                rotor.advance(dt)
                tick(from: sector)
            }
            for node in parts { node.zRotation = rotor.angle }
        case .bounce:
            guard contacts.isEmpty else { return }
            var force = Vector.zero
            if canTilt, let data = motion.deviceMotion {
                let g = data.gravity
                let a = data.userAcceleration
                force = Ball.acceleration(gravity: Vector(g.x,g.y), shake: Vector(a.x,a.y))
            }
            let impact = ball.advance(dt, acceleration: force, material: material)
            if impact > 0 {
                feedback.play(.impact(material), min(1, 0.11 + impact/980))
                if material == .rubber && !reduced {
                    parts[1].run(.sequence([.scale(to: 0.94, duration: 0.035), .scale(to: 1, duration: 0.08)]))
                }
            }
            drawBall()
        default: break
        }
    }

    func refill() {
        guard toy == .pop else { return }
        wake()
        world.removeAllActions()
        sheet = BubbleSheet()
        for (i,node) in parts.enumerated() {
            node.removeAllActions()
            node.texture = SKTexture(imageNamed: "Bubble")
            node.setScale(reduced ? 1 : 0.65)
            if !reduced {
                node.run(.sequence([.wait(forDuration: Double(i/5)*0.021),.scale(to: 1, duration: 0.11)]))
            }
        }
    }

    private func pop(_ a: Vector, _ b: Vector) {
        let hits = sheet.sweep(from: a, to: b)
        for i in hits {
            let node = parts[i]
            node.removeAllActions()
            node.texture = SKTexture(imageNamed: "Spent")
            node.setScale(1)
            if !reduced {
                node.run(.sequence([.scale(to: 0.86,duration: 0.035),.scale(to: 1,duration: 0.085)]))
            }
            feedback.play(.pop(Int.random(in: 0..<5)),Double.random(in: 0.72...1))
        }
        if !hits.isEmpty && sheet.empty {
            world.run(.sequence([.wait(forDuration: 0.65),.run { [weak self] in self?.refill() }]))
        }
    }

    private func key(_ i: Int, down: Bool, silent: Bool = false) {
        let node = parts[i]
        let target = keyPoint(i) + Vector(0, down ? -4 : 0)
        node.removeAllActions()
        node.run(.group([.move(to: target.point,duration: 0.025),.scale(to: down ? 0.92 : 1,duration: 0.025)]))
        if !silent { feedback.play(down ? .down(i%3) : .up,down ? 0.88 : 0.35) }
    }

    private func release(_ index: Int, cancelled: Bool = false) {
        let node = parts[index]
        if toy == .click {
            key(index,down: false,silent: cancelled)
        } else if toy == .flick {
            let amount = min(1, 0.64 + abs(node.yScale - 1) * 1.5)
            node.removeAllActions()
            node.yScale = 1
            if cancelled { return }
            feedback.play(.pluck(index),amount)
            if !reduced {
                node.run(.sequence([.customAction(withDuration: 0.52) { node, t in
                    node.yScale = 1 + 0.15 * amount * exp(-9*t) * sin(77*t)
                }, .scaleY(to: 1, duration: 0)]))
            }
        }
    }

    private func changeIndex(_ index: Int?, contact: inout Contact, point: Vector) {
        if contact.index != index {
            if let old = contact.index { release(old) }
            contact.index = index
            contact.startY = point.y
            if let i = index {
                if toy == .click { key(i,down: true) }
                else { parts[i].removeAllActions() }
            }
        }
        if toy == .flick, let i = index {
            parts[i].yScale = min(1.18,max(0.62,0.93 + (contact.startY-point.y)/200))
        }
    }

    private func sample(_ touch: UITouch, began: Bool, identity: UITouch? = nil) {
        wake()
        let p = touch.location(in: world)
        let point = Vector(p.x,p.y)
        let finger = identity ?? touch
        var contact = contacts[finger] ?? Contact(point: point, time: touch.timestamp)
        let dt = touch.timestamp - contact.time
        let delta = point - contact.point
        if !began && delta.length < 0.01 { return }
        switch toy {
        case .spin, .ratchet:
            if began {
                guard contacts.isEmpty, point.length < (toy == .spin ? 204 : 171) else { return }
                if abs(rotor.speed) > 1 { feedback.play(.brake,0.44) }
                rotor.speed = 0
            } else {
                let old = rotor.sector
                let atHub = min(contact.point.length, point.length) < 28
                if toy == .spin && atHub { contact.hubPush = true }
                if contact.hubPush {
                    // A straight swipe through the hub has no well-defined angle.
                    let push = abs(delta.x) >= abs(delta.y) ? delta.x : delta.y
                    rotor.turn(push / 94, duration: dt)
                } else if !atHub {
                    rotor.turn(contact.point.angle(to: point), duration: dt)
                }
                tick(from: old)
            }
        case .bounce:
            if began {
                guard contacts.isEmpty, abs(point.x) <= 161, abs(point.y) <= 186 else { return }
                throwSpeed = .zero
            } else {
                throwSpeed = 0.31 * throwSpeed + 0.69 * delta / max(0.005,dt)
            }
            ball.hold(point)
            drawBall()
        case .pop:
            pop(contact.point,point)
        case .click:
            let index = (0..<9).first { i in
                let v = keyPoint(i) - point
                return abs(v.x) <= 49.5 && abs(v.y) <= 49.5
            }
            changeIndex(available(index, for: finger),contact: &contact,point: point)
        case .flick:
            let index = (0..<5).first { i in
                abs(point.x-Double(i-2)*54) < 27 && point.y < 78 && point.y > 60-lengths[i]
            }
            changeIndex(available(index, for: finger),contact: &contact,point: point)
        }
        contact.point = point
        contact.time = touch.timestamp
        contacts[finger] = contact
    }

    private func available(_ index: Int?, for finger: UITouch) -> Int? {
        guard let index else { return nil }
        return contacts.contains { $0.key !== finger && $0.value.index == index } ? nil : index
    }

    private func finish(_ contact: Contact, cancelled: Bool) {
        wake()
        if let i = contact.index { release(i,cancelled: cancelled) }
        if toy == .bounce { ball.velocity = cancelled ? .zero : throwSpeed.limited(to: 2200) }
        if cancelled { rotor.speed = 0 }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard active else { return }
        feedback.prepare()
        for touch in touches { sample(touch, began: true) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches where contacts[touch] != nil {
            for item in event?.coalescedTouches(for: touch) ?? [touch] {
                // Coalesced touches are snapshots with different identities.
                sample(item,began: false,identity: touch)
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches where contacts[touch] != nil {
            sample(touch,began: false)
            if let c = contacts.removeValue(forKey: touch) {
                let held = touch.timestamp - c.time > 0.084
                if held { rotor.speed = 0; throwSpeed = .zero }
                finish(c,cancelled: false)
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if let c = contacts.removeValue(forKey: touch) { finish(c,cancelled: true) }
        }
    }

    // VoiceOver and Switch Control can play each toy without a directional gesture.
    func activate() {
        wake()
        switch toy {
        case .spin: rotor.speed = rotor.speed == 0 ? 21 : 0
        case .ratchet:
            rotor.angle += .pi / 24
            feedback.play(.notch,0.68)
        case .bounce: ball.velocity = Vector(ball.position.x > 0 ? -650 : 650, 950)
        case .pop:
            if let i = (0..<BubbleSheet.count).first(where: { !sheet.popped.contains($0) }) {
                let p = BubbleSheet.center(i)
                pop(p,p)
            } else { refill() }
        case .flick: release(nextAction % 5)
        case .click:
            let i = nextAction % 9
            key(i,down: true)
            world.run(.sequence([.wait(forDuration: 0.12),.run { [weak self] in self?.release(i) }]))
        }
        nextAction += 1
    }
}
