import Foundation

/// A plain text file with one entry per line, for lists that are too long for the settings.
public struct LineFile {
    public let url: URL

    public init(_ url: URL) { self.url = url }

    public var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    /// Empty when there is no file yet, and nil when there is one that can't be read.
    public func read() -> [String]? {
        guard exists else { return [] }
        guard let data = try? Data(contentsOf: url) else { return nil }
        // Another app may have saved it in its own encoding. Most words are plain letters, so read what can be read.
        var encoding = String.Encoding.utf8
        let text = String(data: data, encoding: .utf8) ?? (try? String(contentsOf: url, usedEncoding: &encoding)) ?? String(decoding: data, as: UTF8.self)
        return text.split(whereSeparator: \.isNewline).map(String.init)
    }

    /// Never writes over a file that can't be read. Returns whether it worked.
    @discardableResult
    public func write(_ lines: [String]) -> Bool {
        guard !exists || FileManager.default.isReadableFile(atPath: url.path) else { return false }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        return (try? lines.map { $0 + "\n" }.joined().write(to: url, atomically: true, encoding: .utf8)) != nil
    }
}
