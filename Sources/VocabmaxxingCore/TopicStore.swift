import Foundation

/// Reads and writes the folder of topic files.
public final class TopicStore {
    public enum Failure: LocalizedError {
        case badName
        case nameTaken(String)

        public var errorDescription: String? {
            switch self {
            case .badName: return "Type a name for the topic."
            case .nameTaken(let name): return "There is already a topic called “\(name)”. Pick another name."
            }
        }
    }

    public let folder: URL
    private let files = FileManager.default
    /// Topics that were read before, so changing one word does not read every file again.
    private var known: [String: (stamp: String, topic: Topic)] = [:]

    public init(folder: URL) {
        self.folder = folder
    }

    public func load() -> [Topic] {
        var read: [String: (stamp: String, topic: Topic)] = [:]
        let topics = topicFiles().compactMap { file -> Topic? in
            let name = file.deletingPathExtension().lastPathComponent, stamp = Self.stamp(file)
            if let same = known[name], same.stamp == stamp {
                read[name] = same
                return same.topic
            }
            guard let text = Self.read(file) else { return nil }
            let topic = Topic(name: name, csv: text)
            read[name] = (stamp, topic)
            return topic
        }
        known = read
        return topics
    }

    /// Changes whenever a topic file is added, removed or edited. Cheap enough to check often.
    public func fingerprint() -> String {
        topicFiles().map(Self.stamp).joined(separator: "\n")
    }

    private static func stamp(_ file: URL) -> String {
        let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
        return "\(file.lastPathComponent)|\(values?.contentModificationDate?.timeIntervalSince1970 ?? 0)|\(values?.fileSize ?? 0)"
    }

    public func save(_ topic: Topic) throws {
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try topic.csv.write(to: url(topic.name), atomically: true, encoding: .utf8)
    }

    /// Returns the name used, which can differ slightly because it has to be a valid file name.
    public func create(_ name: String) throws -> String {
        let name = try available(name)
        try save(Topic(name: name))
        return name
    }

    public func rename(_ old: String, to new: String) throws -> String {
        let clean = try Self.fileName(new)
        if clean == old { return old }
        // Changing only upper and lower case is the same file on most Macs.
        let name = clean.lowercased() == old.lowercased() ? clean : try available(clean)
        try files.moveItem(at: url(old), to: url(name))
        return name
    }

    public func trash(_ name: String) throws {
        try files.trashItem(at: url(name), resultingItemURL: nil)
    }

    /// Saves starter topics (name and CSV text) the user has not been given before. A deleted starter stays deleted.
    /// `given` has every starter handed out so far, `written` only the ones whose file was made just now.
    public func installStarters(_ starters: [String: String], alreadyGiven: Set<String>) -> (given: Set<String>, written: Set<String>) {
        var given = alreadyGiven, written: Set<String> = []
        try? files.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, csv) in starters where !given.contains(name) {
            if !files.fileExists(atPath: url(name).path) {
                guard (try? csv.write(to: url(name), atomically: true, encoding: .utf8)) != nil else { continue }
                written.insert(name)
            }
            given.insert(name)
        }
        return (given, written)
    }

    /// Adds words that are new in this version of the app to starter topics the user already has.
    /// Everything the user wrote stays as it is, byte for byte, and a word they deleted does not come back.
    /// A topic the user made themselves can have the same name as a starter. It has no word that was given before, so it is left alone.
    /// `givenWords` has a key for every starter word handed out so far. Returns it with the new ones,
    /// and whether every file could be read and written. If not, try again later.
    public func addNewWords(_ starters: [String: String], to topics: Set<String>, written: Set<String> = [],
                            givenWords: Set<String>) -> (given: Set<String>, isDone: Bool) {
        var given = givenWords, isDone = true
        for (name, csv) in starters where topics.contains(name) {
            let words = Topic(name: name, csv: csv).words
            let keys = words.map { Self.key(name, $0.term) }
            guard words.indices.contains(where: { !given.contains(keys[$0]) }) else { continue }
            if !written.contains(name), files.fileExists(atPath: url(name).path) {
                // Only UTF-8: adding to another encoding would damage the file.
                guard let data = try? Data(contentsOf: url(name)), let text = String(data: data, encoding: .utf8) else { isDone = false; continue }
                let have = Set(Topic(name: name, csv: text).words.map { $0.term.lowercased() })
                guard have.contains(where: { given.contains(Self.key(name, $0)) }) else { continue }
                let new = words.indices.filter { !given.contains(keys[$0]) && !have.contains(words[$0].term.lowercased()) }.map { words[$0] }
                if !new.isEmpty {
                    guard let ending = Topic.ending(text, with: new),
                          (try? (data + Data(ending.utf8)).write(to: url(name), options: .atomic)) != nil else { isDone = false; continue }
                }
            }
            given.formUnion(keys)
        }
        return (given, isDone)
    }

    public static func key(_ topic: String, _ term: String) -> String { "\(topic)\t\(term.lowercased())" }

    // MARK: Files

    private func topicFiles() -> [URL] { Self.csvFiles(in: folder) }

    private func url(_ name: String) -> URL { folder.appendingPathComponent(name + ".csv") }

    private func available(_ name: String) throws -> String {
        let name = try Self.fileName(name)
        guard !files.fileExists(atPath: url(name).path) else { throw Failure.nameTaken(name) }
        return name
    }

    static func fileName(_ name: String) throws -> String {
        let clean = name.components(separatedBy: CharacterSet(charactersIn: "/:\n\r")).joined(separator: "-")
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ".")))
        guard !clean.isEmpty else { throw Failure.badName }
        return String(clean.prefix(80))
    }

    private static func csvFiles(in folder: URL) -> [URL] {
        let found = try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: .skipsHiddenFiles)
        return (found ?? []).filter { $0.pathExtension.lowercased() == "csv" }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private static func read(_ file: URL) -> String? {
        // Older Excel versions do not save UTF-8.
        (try? String(contentsOf: file, encoding: .utf8)) ?? (try? String(contentsOf: file, encoding: .windowsCP1252))
    }
}
