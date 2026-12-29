import AppKit

/// The pop sound: a round tone that slides up fast and fades out. Made in code, so the app needs no sound file.
enum Pop {
    static func makeSound() -> NSSound? { NSSound(data: wav()) }

    static func wav() -> Data {
        let rate = 44100, count = 9702 // 0.22 seconds
        var data = Data("RIFF".utf8)
        func add(_ values: Int32...) {
            for value in values { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        }
        add(Int32(36 + count * 2))
        data.append(contentsOf: "WAVEfmt ".utf8)
        add(16, 1 | 1 << 16, Int32(rate), Int32(rate * 2), 2 | 16 << 16) // plain samples, 1 channel, 16 bits
        data.append(contentsOf: "data".utf8)
        add(Int32(count * 2))

        var phase = 0.0, noise = 0.0, seed: UInt32 = 4
        for index in 0..<count {
            let time = Double(index) / Double(rate)
            func fade(_ seconds: Double) -> Double { exp(-time / seconds) }
            phase += 2 * .pi * (360 + 520 * (1 - fade(0.022))) / Double(rate) // slides from 360 to 880 Hz
            seed = seed &* 1_664_525 &+ 1_013_904_223
            noise += 0.25 * (Double(seed) / 2_147_483_648 - 1 - noise)
            let tone = sin(phase) * (fade(0.030) + 0.16 * fade(0.075)) // the pop and its soft tail
                + 0.12 * sin(2 * phase) * fade(0.016) // warmth
                + 0.22 * noise * fade(0.003) // muffled tick at the start
            let attack = 0.5 - 0.5 * cos(.pi * min(time / 0.003, 1))
            let release = min((0.22 - time) / 0.02, 1)
            let sample = Int16(max(-1, min(1, tone * attack * release * 0.75)) * 32767)
            withUnsafeBytes(of: sample.littleEndian) { data.append(contentsOf: $0) }
        }
        return data
    }
}
