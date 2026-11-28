// Synthesises the video's sound effects from cues.json (written by `render <dir> cues`)
// into one 48 kHz stereo WAV. Every sound is generated here from sine waves and noise,
// so there is nothing to license.
// Usage: .build/sfx <cues.json> <out.wav>
import Foundation

let sr = 48_000.0

struct Cues: Decodable {
    let duration: Double
    let cues: [[Cue]]
    enum Cue: Decodable {
        case number(Double), text(String)
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let d = try? c.decode(Double.self) { self = .number(d) } else { self = .text(try c.decode(String.self)) }
        }
        var number: Double { if case .number(let d) = self { return d }; return 0 }
        var text: String { if case .text(let s) = self { return s }; return "" }
    }
}

/// Deterministic noise, so every render sounds the same.
var noiseState: UInt32 = 12345
func noise() -> Double {
    noiseState = noiseState &* 1_664_525 &+ 1_013_904_223
    return Double(noiseState) / Double(UInt32.max) * 2 - 1
}

/// A short sound as mono samples.
func synth(_ kind: String) -> [Double] {
    func make(_ seconds: Double, _ f: (Double, Int) -> Double) -> [Double] {
        (0..<Int(seconds * sr)).map { f(Double($0) / sr, $0) }
    }
    func bell(_ f0: Double, _ decay: Double, _ amp: Double) -> [Double] {
        make(1.4) { t, _ in
            let attack = 1 - exp(-t * 900)
            let partials = sin(2 * .pi * f0 * t) + 0.35 * sin(2 * .pi * f0 * 2.76 * t) * exp(-t * 4)
                         + 0.12 * sin(2 * .pi * f0 * 5.4 * t) * exp(-t * 9)
            return amp * attack * exp(-t * decay) * partials
        }
    }
    switch kind {
    case "tick":      // word landing: a short bright click
        return make(0.07) { t, _ in 0.32 * sin(2 * .pi * 3200 * t) * exp(-t * 90) + 0.12 * noise() * exp(-t * 400) }
    case "type":      // a soft key press
        return make(0.04) { t, _ in 0.16 * sin(2 * .pi * 2300 * t) * exp(-t * 160) + 0.08 * noise() * exp(-t * 350) }
    case "pop":       // a card popping out: a quick downward blip
        var phase = 0.0
        return make(0.18) { t, _ in
            phase += 2 * .pi * (520 + 760 * exp(-t * 38)) / sr
            return 0.42 * sin(phase) * (1 - exp(-t * 900)) * exp(-t * 24)
        }
    case "ting":      // the icon: a clear bell
        return bell(1568, 4.2, 0.30)
    case "ting2":     // a word found: a lighter, higher bell
        return bell(2093, 6.5, 0.20)
    case "restore":   // a file coming back: two rising notes
        let a = bell(1319, 7, 0.18), b = bell(1976, 6, 0.20)
        let gap = Int(0.075 * sr)
        return (0..<(a.count + gap)).map { i in (i < a.count ? a[i] : 0) + (i >= gap ? b[i - gap] : 0) }
    case "trash":     // a file dropping into the Trash: a soft thud with a paper rustle
        var phase = 0.0, lp = 0.0
        return make(0.4) { t, _ in
            phase += 2 * .pi * (55 + 110 * exp(-t * 22)) / sr
            lp += 0.25 * (noise() - lp)
            return 0.55 * sin(phase) * exp(-t * 16) + 0.22 * lp * exp(-t * 30)
        }
    case "whoosh":    // movement: noise swept through a filter, swelling and fading
        var lp1 = 0.0, lp2 = 0.0
        let length = 0.55
        return make(length) { t, _ in
            let x = t / length
            let cutoff = 250 + 3800 * sin(.pi * min(1, x * 1.1))
            let a = 1 - exp(-2 * .pi * cutoff / sr)
            lp1 += a * (noise() - lp1); lp2 += a * (lp1 - lp2)
            return 0.55 * lp2 * pow(sin(.pi * x), 2)
        }
    case "click":     // the Undo button
        return make(0.05) { t, _ in 0.45 * sin(2 * .pi * 4200 * t) * exp(-t * 300) + 0.2 * noise() * exp(-t * 900) }
    case "impact":    // a cut to a full-screen colour card: a low hit
        var phase = 0.0, lp = 0.0
        return make(0.7) { t, _ in
            phase += 2 * .pi * (42 + 70 * exp(-t * 14)) / sr
            lp += 0.15 * (noise() - lp)
            return 0.7 * sin(phase) * exp(-t * 7) + 0.25 * lp * exp(-t * 45)
        }
    case "scan":      // reading the screenshot: a quiet shimmer
        return make(1.5) { t, _ in
            let env = sin(.pi * min(1, t / 1.5)) * 0.07
            return env * (sin(2 * .pi * 2637 * t) + sin(2 * .pi * 3136 * t + 1)) * (0.6 + 0.4 * sin(2 * .pi * 11 * t))
        }
    default:
        return []
    }
}

let args = CommandLine.arguments
guard args.count == 3, let data = FileManager.default.contents(atPath: args[1]),
      let cues = try? JSONDecoder().decode(Cues.self, from: data) else {
    print("usage: sfx <cues.json> <out.wav>"); exit(1)
}
let frames = Int(cues.duration * sr)
var left = [Double](repeating: 0, count: frames), right = left
var cache: [String: [Double]] = [:]
// Level of each kind against the music (measured: these make each one clearly audible
// without covering the music; the low "impact" reads louder than it measures).
let level: [String: Double] = ["tick": 1.8, "ting": 1.7, "ting2": 2.4, "restore": 1.9, "click": 2.0,
                               "whoosh": 1.4, "scan": 1.5, "impact": 0.5, "type": 1.3]
for (i, c) in cues.cues.enumerated() {
    let t = c[0].number, kind = c[1].text, gain = c[2].number * (level[kind] ?? 1)
    let sound = cache[kind] ?? synth(kind)
    cache[kind] = sound
    let pan = [-0.25, 0.15, -0.1, 0.25, 0.0][i % 5]            // slight left/right variety
    let start = Int(t * sr)
    for (j, v) in sound.enumerated() where start + j >= 0 && start + j < frames {
        left[start + j] += v * gain * (1 - pan)
        right[start + j] += v * gain * (1 + pan)
    }
}
// 16-bit stereo WAV.
var wav = Data()
func put<T>(_ v: T) { withUnsafeBytes(of: v) { wav.append(contentsOf: $0) } }
wav.append(contentsOf: "RIFF".utf8); put(UInt32(36 + frames * 4).littleEndian)
wav.append(contentsOf: "WAVEfmt ".utf8); put(UInt32(16).littleEndian); put(UInt16(1).littleEndian)
put(UInt16(2).littleEndian); put(UInt32(sr).littleEndian); put(UInt32(sr * 4).littleEndian)
put(UInt16(4).littleEndian); put(UInt16(16).littleEndian)
wav.append(contentsOf: "data".utf8); put(UInt32(frames * 4).littleEndian)
for i in 0..<frames {
    // Written at half level so overlapping sounds never clip; make.sh turns it back up.
    put(Int16(max(-1, min(1, left[i] * 0.5)) * 32767).littleEndian)
    put(Int16(max(-1, min(1, right[i] * 0.5)) * 32767).littleEndian)
}
try! wav.write(to: URL(fileURLWithPath: args[2]))
print("wrote \(cues.cues.count) sounds")
