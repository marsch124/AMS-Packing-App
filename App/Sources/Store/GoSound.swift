import AVFoundation

/// The sound of All Systems Go (0.136): three rising notes and a chord, made here — no sound file.
/// The iPhone's silent switch silences it, and music that is playing goes on. Since 0.139 he picks one of a few,
/// or none (his pick 19) — on this device.
enum GoSound: String, CaseIterable, Identifiable {
    case rising, bells, chime, fanfare, none
    var id: String { rawValue }

    var title: String {
        switch self {
        case .rising: return "Three rising notes"
        case .bells: return "Two bells"
        case .chime: return "Soft chime"
        case .fanfare: return "Little fanfare"
        case .none: return "No sound"
        }
    }

    static let key = "ams.edc.goSound"
    static var chosen: GoSound { UserDefaults.standard.string(forKey: key).flatMap(GoSound.init(rawValue:)) ?? .rising }

    /// From one note to the next; the panel's three marks land on them.
    static let beat = 0.17
    private static var players: [GoSound: AVAudioPlayer] = [:]

    static func play(_ sound: GoSound = chosen) {
        guard !AMSPackingApp.testing else { return }
        for (s, p) in players where s != sound { p.stop() }
        guard sound != .none else { return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        #endif
        if players[sound] == nil { players[sound] = try? AVAudioPlayer(data: sound.wav()) }
        players[sound]?.currentTime = 0
        players[sound]?.play()
    }

    /// Each note: its pitch, when it starts, how loud.
    private var notes: [(hz: Double, at: Double, loud: Double)] {
        let b = GoSound.beat
        switch self {
        // G4, C5, E5 one by one, then C major from C5 to C6.
        case .rising: return [(392.0, 0.0, 0.30), (523.25, b, 0.30), (659.25, b * 2, 0.30),
                              (523.25, b * 3, 0.17), (659.25, b * 3, 0.17), (783.99, b * 3, 0.17), (1046.5, b * 3, 0.13)]
        case .bells: return [(1046.5, 0, 0.34), (783.99, b * 2.4, 0.34)]
        case .chime: return [(523.25, 0, 0.22), (783.99, 0.05, 0.18), (1318.5, 0.10, 0.10)]
        case .fanfare: return [(523.25, 0, 0.28), (523.25, b * 0.75, 0.28), (523.25, b * 1.5, 0.28),
                               (659.25, b * 2.25, 0.24), (783.99, b * 2.25, 0.20), (1046.5, b * 2.25, 0.14)]
        case .none: return []
        }
    }
    /// How fast a note dies away, and its overtones: (times the pitch, how strong).
    private var fall: Double { self == .bells ? 2.6 : self == .chime ? 2.2 : 3.6 }
    private var over: [(Double, Double)] { self == .bells ? [(2.76, 0.30), (5.40, 0.10)] : self == .chime ? [(2, 0.08)] : [(2, 0.22), (3, 0.07)] }

    func wav() -> Data {
        let rate = 44_100.0, length = 1.7
        var mix = [Double](repeating: 0, count: Int(rate * length))
        for note in notes {
            let first = Int(note.at * rate)
            for n in first..<mix.count {
                let t = Double(n - first) / rate
                let shape = min(t / (self == .chime ? 0.05 : 0.008), 1) * exp(-t * fall)
                mix[n] += note.loud * shape * over.reduce(sin(2 * .pi * note.hz * t)) { $0 + $1.1 * sin(2 * .pi * note.hz * $1.0 * t) }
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
