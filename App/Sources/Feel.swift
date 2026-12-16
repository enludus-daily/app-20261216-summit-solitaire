import AVFoundation
import UIKit

/// 手応えの音（その場で作る短い音。外の音源は使わない）と振動。
/// 音量の段階：めくる 0.4・札 0.5・登る 0.45・天気 0.5・小屋 0.55・頂上 0.8
@MainActor
final class Feel {
    static let shared = Feel()

    enum Sound: CaseIterable {
        /// 木札を取る（こつん）
        case knock
        /// 雪を踏んで登る（ざくっ）
        case crunch
        /// つながらない札（こつ・低い）
        case miss
        /// 山札をめくる（ぱらり）
        case flip
        /// 天気が変わる（ひゅう）
        case wind
        /// 山小屋の薪（ぱちっ）
        case crackle
        /// 頂上の鐘（4 音）
        case summit
        /// 力尽きる（下がる 2 音）
        case tired
    }

    var soundOn = true
    var hapticsOn = true
    /// 撮影・UI テストでは鳴らさない
    var allowed = true

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var next = 0
    private var started = false
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)

    private init() {}

    private func start() {
        guard !started, let format else { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for _ in 0..<5 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        for s in Sound.allCases { buffers[s] = Self.make(s, format: format) }
        try? engine.start()
    }

    /// pitch：連続の数で音を上げる（1.0 が基本）
    func play(_ sound: Sound, volume: Float = 0.5, pitch: Float = 1) {
        guard allowed, soundOn else { return }
        start()
        guard engine.isRunning, let buffer = buffers[sound], !players.isEmpty else { return }
        let p = players[next % players.count]
        next += 1
        p.volume = volume
        p.scheduleBuffer(pitch == 1 ? buffer : (Self.shifted(buffer, by: pitch) ?? buffer), at: nil, options: .interrupts)
        if !p.isPlaying { p.play() }
    }

    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 1) {
        guard allowed, hapticsOn else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: max(0.2, min(1, intensity)))
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard allowed, hapticsOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    func select() {
        guard allowed, hapticsOn else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// 音の高さを変えた写し（間引き・補間。短い音なので軽い）
    private static func shifted(_ src: AVAudioPCMBuffer, by factor: Float) -> AVAudioPCMBuffer? {
        guard let input = src.floatChannelData?[0] else { return nil }
        let n = Int(Float(src.frameLength) / factor)
        guard n > 0, let out = AVAudioPCMBuffer(pcmFormat: src.format, frameCapacity: AVAudioFrameCount(n)),
              let data = out.floatChannelData?[0] else { return nil }
        out.frameLength = AVAudioFrameCount(n)
        let last = Int(src.frameLength) - 1
        for i in 0..<n {
            let pos = Float(i) * factor
            let a = min(last, Int(pos))
            let b = min(last, a + 1)
            let t = pos - Float(a)
            data[i] = input[a] * (1 - t) + input[b] * t
        }
        return out
    }

    private static func make(_ s: Sound, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let length: Double = switch s {
        case .knock: 0.12
        case .crunch: 0.1
        case .miss: 0.14
        case .flip: 0.16
        case .wind: 0.8
        case .crackle: 0.35
        case .summit: 1.3
        case .tired: 0.7
        }
        let frames = AVAudioFrameCount(rate * length)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), let data = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frames
        var seed: UInt32 = 27_182
        func noise() -> Float {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Float(seed >> 8) / Float(1 << 24) * 2 - 1
        }
        var low: Float = 0
        var band: Float = 0
        for i in 0..<Int(frames) {
            let t = Double(i) / rate
            let u = t / length
            var v: Float = 0
            switch s {
            case .knock:
                // 木をたたく：短い共鳴 2 つ
                let env = exp(-t * 48)
                v = Float((sin(2 * .pi * 720 * t) * 0.6 + sin(2 * .pi * 1_180 * t) * 0.35) * env) * 0.8
            case .crunch:
                band += (noise() - band) * 0.5
                v = band * Float(exp(-t * 40)) * 0.8
            case .miss:
                let env = exp(-t * 30)
                v = Float(sin(2 * .pi * 180 * t) * env) * 0.6
            case .flip:
                // 紙と木のこすれ：上がっていく細い雑音
                low += (noise() - low) * Float(0.15 + 0.5 * u)
                v = low * Float(sin(u * .pi)) * 0.9
            case .wind:
                low += (noise() - low) * Float(0.03 + 0.04 * sin(u * .pi * 3))
                v = low * Float(sin(u * .pi)) * 3.2
            case .crackle:
                let pop = (i % 3_100 < 90) ? noise() * 0.9 : 0
                low += (noise() - low) * 0.08
                v = (pop + low * 0.4) * Float(1 - u)
            case .summit:
                // 鐘：ソ・ド・ミ・ソ（倍音つき）
                let notes: [Double] = [392, 523.25, 659.25, 783.99]
                let idx = min(3, Int(t / 0.18))
                let lt = t - Double(idx) * 0.18
                let f = notes[idx]
                let env = exp(-lt * (idx == 3 ? 2.6 : 7))
                v = Float((sin(2 * .pi * f * lt) + 0.4 * sin(2 * .pi * f * 2.76 * lt)) * env) * 0.3
            case .tired:
                let f = t < 0.3 ? 392.0 : 293.66
                let lt = t < 0.3 ? t : t - 0.3
                v = Float(sin(2 * .pi * f * lt) * exp(-lt * 6)) * 0.35
            }
            data[i] = max(-1, min(1, v))
        }
        return buf
    }
}
