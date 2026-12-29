import Foundation

/// Just enough CSV to read and write files from Numbers, Excel, Google Sheets and text editors.
public enum CSV {
    public static func parse(_ text: String) -> [[String]] {
        // Work on scalars: Swift treats "\r\n" as one Character.
        var scalars = Array(text.unicodeScalars)
        if scalars.first == "\u{FEFF}" { scalars.removeFirst() }
        let delimiter = delimiter(of: scalars)

        var rows: [[String]] = []
        var row: [String] = []
        var field = String.UnicodeScalarView()
        var quoted = false
        var index = 0

        func endField() {
            row.append(String(field))
            field = String.UnicodeScalarView()
        }
        func endRow() {
            endField()
            if row != [""] { rows.append(row) }
            row = []
        }

        while index < scalars.count {
            let scalar = scalars[index]
            let next = index + 1 < scalars.count ? scalars[index + 1] : nil
            if quoted {
                if scalar == "\"", next == "\"" {
                    field.append("\"")
                    index += 1
                } else if scalar == "\"" {
                    quoted = false
                } else {
                    field.append(scalar)
                }
            } else if scalar == "\"", field.isEmpty {
                quoted = true
            } else if scalar == delimiter {
                endField()
            } else if scalar == "\n" || scalar == "\r" {
                if scalar == "\r", next == "\n" { index += 1 }
                endRow()
            } else {
                field.append(scalar)
            }
            index += 1
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        return rows
    }

    public static func encode(_ rows: [[String]]) -> String {
        rows.map { $0.map(escape).joined(separator: ",") + "\n" }.joined()
    }

    /// Excel saves with semicolons in some countries, so look at the first line.
    private static func delimiter(of scalars: [Unicode.Scalar]) -> Unicode.Scalar {
        let header = scalars.prefix { $0 != "\n" && $0 != "\r" }
        return header.contains(";") && !header.contains(",") ? ";" : ","
    }

    private static func escape(_ field: String) -> String {
        let special: Set<Unicode.Scalar> = [",", ";", "\"", "\n", "\r"]
        guard field.unicodeScalars.contains(where: special.contains) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
