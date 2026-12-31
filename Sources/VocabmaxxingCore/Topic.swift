import Foundation

/// A named list of words. Each topic is one CSV file, and the file name is the topic name.
public struct Topic: Equatable {
    public var name: String
    public var words: [Word]

    public static let columns = ["word", "meaning", "short", "example", "important"]

    public init(name: String, words: [Word] = []) {
        self.name = name
        self.words = words
    }

    /// Columns may be in any order when the first row names them. Without that row, `columns` order is used.
    public init(name: String, csv: String) {
        var rows = CSV.parse(csv)
        var header = Self.columns
        if let first = rows.first?.map({ $0.trimmed.lowercased() }), first.contains("word") {
            header = first
            rows.removeFirst()
        }
        self.name = name
        words = rows.compactMap { row in
            func value(_ column: String) -> String {
                guard let index = header.firstIndex(of: column), row.indices.contains(index) else { return "" }
                return row[index].trimmed
            }
            guard !value("word").isEmpty else { return nil }
            return Word(term: value("word"), meaning: value("meaning"), short: value("short"), example: value("example"),
                        important: ["yes", "y", "true", "1", "x", "*"].contains(value("important").lowercased()))
        }
    }

    public var csv: String {
        let rows = words.filter { !$0.term.trimmed.isEmpty }
            .map { [$0.term, $0.meaning, $0.short, $0.example, $0.important ? "yes" : ""] }
        return CSV.encode([Self.columns] + rows)
    }
}

extension Topic {
    /// What to put at the end of a file to add these words, in the columns the file has. Nil when the file is broken off.
    static func ending(_ csv: String, with words: [Word]) -> String? {
        let (rows, delimiter, isWhole) = CSV.read(csv)
        guard isWhole else { return nil }
        let first = rows.first?.map { $0.trimmed.lowercased() } ?? []
        let header = first.contains("word") ? first : columns
        let added = words.map { word -> [String] in
            let values = ["word": word.term, "meaning": word.meaning, "short": word.short, "example": word.example,
                          "important": word.important ? "yes" : ""]
            return header.map { values[$0] ?? "" }
        }
        let gap = csv.isEmpty || csv.hasSuffix("\n") || csv.hasSuffix("\r\n") ? "" : "\n"
        return gap + CSV.encode(added, delimiter: delimiter)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
