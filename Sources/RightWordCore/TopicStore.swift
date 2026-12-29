import Foundation

/// Reads and writes the folder of topic files.
public struct TopicStore {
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

    public init(folder: URL) {
        self.folder = folder
    }

    public func load() -> [Topic] {
        topicFiles().compactMap { file in
            guard let text = Self.read(file) else { return nil }
            return Topic(name: file.deletingPathExtension().lastPathComponent, csv: text)
        }
    }

    /// Changes whenever a topic file is added, removed or edited. Cheap enough to check often.
    public func fingerprint() -> String {
        topicFiles().map { file in
            let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            return "\(file.lastPathComponent)|\(values?.contentModificationDate?.timeIntervalSince1970 ?? 0)|\(values?.fileSize ?? 0)"
        }.joined(separator: "\n")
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

    /// Copies starter topics the user has not been given before. A deleted starter stays deleted.
    /// Returns the names of every starter handed out so far.
    public func installStarters(from source: URL, alreadyGiven: Set<String>) -> Set<String> {
        var given = alreadyGiven
        try? files.createDirectory(at: folder, withIntermediateDirectories: true)
        for file in Self.csvFiles(in: source) {
            let name = file.deletingPathExtension().lastPathComponent
            guard !given.contains(name) else { continue }
            if !files.fileExists(atPath: url(name).path) {
                guard (try? files.copyItem(at: file, to: url(name))) != nil else { continue }
            }
            given.insert(name)
        }
        return given
    }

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
