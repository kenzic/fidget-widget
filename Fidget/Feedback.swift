import AVFoundation
import CoreHaptics
import UIKit

enum Cue: Hashable {
    case bearing, brake, pop(Int), pluck(Int), impact(Material), notch, down(Int), up

    static let library: [Cue] = [.bearing, .brake, .notch, .up]
        + (0..<5).map(Cue.pop) + (0..<5).map(Cue.pluck)
        + Material.allCases.map(Cue.impact) + (0..<3).map(Cue.down)

    // Fundamental, decay time, noise mix, tactile sharpness.
    var timbre: (Double, Double, Double, Float) {
        switch self {
        case .bearing: return (660, 0.007, 0.67, 0.32)
        case .brake: return (155, 0.015, 0.27, 0.25)
        case .pop(let variant): return (380 + Double(variant)*37, 0.016, 0.25, 0.94)
        case .pluck(let i): return ([392, 329.63, 261.63, 293.66, 440][i], 0.125, 0.10, 0.77)
        case .impact(.steel): return (164, 0.034, 0.24, 0.48)
        case .impact(.rubber): return (115, 0.026, 0.10, 0.09)
        case .impact(.glass): return (1360, 0.058, 0.08, 0.95)
        case .notch: return (895, 0.010, 0.44, 0.88)
        case .down(let kind): return ([233, 432, 672][kind], 0.021, 0.41, [0.3,0.59,0.86][kind])
        case .up: return (950, 0.013, 0.49, 0.72)
        }
    }

    func synthesize(_ format: AVAudioFormat) -> AVAudioPCMBuffer {
        let (frequency, decay, noise, _) = timbre
        let count = AVAudioFrameCount(format.sampleRate * decay * 6)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!
        buffer.frameLength = count
        let samples = buffer.floatChannelData![0]
        for i in 0..<Int(count) {
            let t = Double(i) / format.sampleRate
            var phase = 2 * Double.pi * frequency * t
            if case .pop = self { phase += 18 * (1 - exp(-t * 210)) }
            let hit = Double.random(in: -1...1) * exp(-t * 230)
            let body = sin(phase) + 0.33 * sin(phase * 2.37) + 0.16 * sin(phase * 4.13)
            samples[i] = Float((hit * noise + body * (1 - noise)) * exp(-t/decay) * 0.44)
        }
        return buffer
    }
}

// Serialize engine setup, scheduling and idle shutdown away from touch handling.
private final class SoundBank {
    private let queue = DispatchQueue(label: "Fidget.sound", qos: .userInteractive)
    private let audio = AVAudioEngine()
    private let channels = (0..<10).map { _ in AVAudioPlayerNode() }
    private var bank: [Cue: AVAudioPCMBuffer] = [:]
    private var next = 0
    private var idleTimer: DispatchSourceTimer?

    init() {
        queue.async { [self] in
            let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
            for channel in channels {
                audio.attach(channel)
                audio.connect(channel, to: audio.mainMixerNode, format: format)
            }
            for cue in Cue.library { bank[cue] = cue.synthesize(format) }
        }
    }

    func pause() {
        queue.async { self.stop() }
    }

    private func stop() {
        idleTimer?.cancel()
        idleTimer = nil
        channels.forEach { $0.stop() }
        audio.pause()
    }

    func warm() {
        queue.async { self.start() }
    }

    private func start() {
        if !audio.isRunning {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.ambient)
                try session.setActive(true)
                try audio.start()
            } catch {
                // Retry on the next interaction after an audio interruption.
                return
            }
        }
        if idleTimer == nil {
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.setEventHandler { [weak self] in self?.stop() }
            idleTimer = timer
            timer.resume()
        }
        idleTimer?.schedule(deadline: .now() + 4)
    }

    func play(_ cue: Cue, volume: Float) {
        queue.async { [self] in
            start()
            guard audio.isRunning, let buffer = bank[cue] else { return }
            let channel = channels[next]
            next = (next + 1) % channels.count
            channel.volume = volume
            channel.scheduleBuffer(buffer, at: nil, options: .interrupts)
            if !channel.isPlaying { channel.play() }
        }
    }
}

final class Feedback {
    private let sounds = SoundBank()
    private var haptics: CHHapticEngine?
    private let fallback = UIImpactFeedbackGenerator(style: .light)
    private var lastPulse = -Double.infinity
    private var ready = false
    private var active = false
    private var sound = true
    private var strength: Float = 0.75

    init() {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            haptics = try? CHHapticEngine()
            haptics?.playsHapticsOnly = true
            haptics?.isAutoShutdownEnabled = true
            haptics?.resetHandler = { [weak self] in
                DispatchQueue.main.async { self?.ready = false }
            }
            haptics?.stoppedHandler = { [weak self] _ in
                DispatchQueue.main.async { self?.ready = false }
            }
        }
    }

    func configure(active: Bool, sound: Bool, strength: Double) {
        self.active = active
        self.strength = Float(strength)
        self.sound = sound
        if !active || !sound { sounds.pause() }
        prepare()
        if (!active || strength == 0) && ready {
            haptics?.stop(completionHandler: nil)
            ready = false
        }
    }

    func prepare() {
        if active && sound { sounds.warm() }
        prepareHaptics()
    }

    private func prepareHaptics() {
        guard active, strength > 0, !ready else { return }
        guard let haptics else { fallback.prepare(); return }
        do {
            try haptics.start()
            ready = true
        } catch { ready = false }
    }

    func play(_ cue: Cue, _ value: Double) {
        guard active else { return }
        let amount = Float(max(0, min(1, value)))
        if sound { sounds.play(cue, volume: amount) }
        let now = CACurrentMediaTime()
        guard strength > 0, now - lastPulse > 0.024 else { return }
        lastPulse = now
        prepareHaptics()
        let intensity = amount * strength
        guard let haptics, ready else {
            fallback.impactOccurred(intensity: CGFloat(intensity))
            return
        }
        let sharp = cue.timbre.3
        func pulse(_ time: Double, _ scale: Float) -> CHHapticEvent {
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: intensity * scale),
                .init(parameterID: .hapticSharpness, value: sharp)
            ], relativeTime: time)
        }
        var events = [pulse(0, 1)]
        switch cue {
        case .pluck: events += [pulse(0.026, 0.52), pulse(0.053, 0.24), pulse(0.08, 0.11)]
        case .down(2): events.append(pulse(0.02, 0.5))
        case .impact(.steel): events.append(pulse(0.018, 0.25))
        default: break
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            try haptics.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            ready = false
            fallback.impactOccurred(intensity: CGFloat(intensity))
        }
    }
}
