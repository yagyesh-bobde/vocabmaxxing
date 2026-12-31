import Foundation

/// Just enough CSV to read and write files from Numbers, Excel, Google Sheets and text editors.
public enum CSV {
    public static func parse(_ text: String) -> [[String]] { read(text).rows }

    /// Works on bytes, because the included words are a few megabytes. Every character that matters here is one byte.
    /// `isWhole` is false when a quote was never closed, so anything added after it would become part of that field.
    static func read(_ text: String) -> (rows: [[String]], delimiter: String, isWhole: Bool) {
        var bytes = Array(text.utf8)
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes.removeFirst(3) }
        let quote = UInt8(ascii: "\""), newline = UInt8(ascii: "\n"), carriage = UInt8(ascii: "\r")
        let delimiter = delimiter(of: bytes)

        var rows: [[String]] = []
        var row: [String] = []
        var field: [UInt8] = []
        var quoted = false
        var index = 0

        func endField() {
            row.append(String(decoding: field, as: UTF8.self))
            field.removeAll(keepingCapacity: true)
        }
        func endRow() {
            endField()
            if row != [""] { rows.append(row) }
            row = []
        }

        while index < bytes.count {
            let byte = bytes[index]
            let next = index + 1 < bytes.count ? bytes[index + 1] : nil
            if quoted {
                if byte == quote, next == quote {
                    field.append(quote)
                    index += 1
                } else if byte == quote {
                    quoted = false
                } else {
                    field.append(byte)
                }
            } else if byte == quote, field.isEmpty {
                quoted = true
            } else if byte == delimiter {
                endField()
            } else if byte == newline || byte == carriage {
                if byte == carriage, next == newline { index += 1 }
                endRow()
            } else {
                field.append(byte)
            }
            index += 1
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        return (rows, String(UnicodeScalar(delimiter)), !quoted)
    }

    public static func encode(_ rows: [[String]], delimiter: String = ",") -> String {
        rows.map { $0.map(escape).joined(separator: delimiter) + "\n" }.joined()
    }

    /// Excel saves with semicolons in some countries, so look at the first line.
    private static func delimiter(of bytes: [UInt8]) -> UInt8 {
        let comma = UInt8(ascii: ","), semicolon = UInt8(ascii: ";")
        let header = bytes.prefix { $0 != UInt8(ascii: "\n") && $0 != UInt8(ascii: "\r") }
        return header.contains(semicolon) && !header.contains(comma) ? semicolon : comma
    }

    private static func escape(_ field: String) -> String {
        let special: Set<Unicode.Scalar> = [",", ";", "\"", "\n", "\r"]
        guard field.unicodeScalars.contains(where: special.contains) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
