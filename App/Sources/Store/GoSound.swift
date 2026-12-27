import AVFoundation

/// The sound of All Systems Go (0.136): three rising notes and a chord, made here — no sound file.
/// The iPhone's silent switch silences it, and music that is playing goes on.
enum GoSound {
    /// From one note to the next; the panel's three marks land on them.
    static let beat = 0.17
    private static var player: AVAudioPlayer?

    static func play() {
        guard !AMSPackingApp.testing else { return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        #endif
        if player == nil { player = try? AVAudioPlayer(data: wav()) }
        player?.currentTime = 0
        player?.play()
    }

    static func wav() -> Data {
        let rate = 44_100.0, length = 1.7
        var mix = [Double](repeating: 0, count: Int(rate * length))
        // G4, C5, E5 one by one, then C major from C5 to C6.
        for (hz, at, loud) in [(392.0, 0.0, 0.30), (523.25, beat, 0.30), (659.25, beat * 2, 0.30),
                               (523.25, beat * 3, 0.17), (659.25, beat * 3, 0.17), (783.99, beat * 3, 0.17), (1046.5, beat * 3, 0.13)] {
            let first = Int(at * rate)
            for n in first..<mix.count {
                let t = Double(n - first) / rate
                let shape = min(t / 0.008, 1) * exp(-t * 3.6)
                mix[n] += loud * shape * (sin(2 * .pi * hz * t) + 0.22 * sin(4 * .pi * hz * t) + 0.07 * sin(6 * .pi * hz * t))
            }
        }
        var out = Data()
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { out.append(contentsOf: $0) } }
        let bytes = UInt32(mix.count * 2)
        out.append(contentsOf: "RIFF".utf8); put(36 + bytes); out.append(contentsOf: "WAVEfmt ".utf8)
        put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(UInt32(rate)); put(UInt32(rate * 2)); put(UInt16(2)); put(UInt16(16))
        out.append(contentsOf: "data".utf8); put(bytes)
        for (n, v) in mix.enumerated() {
            let fade = min(Double(mix.count - n) / (rate * 0.05), 1)
            put(Int16(max(-1, min(1, v * fade)) * 32_000))
        }
        return out
    }
}
