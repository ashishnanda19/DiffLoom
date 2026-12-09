import Foundation

/// A unified diff of two texts, for showing a change before it is made. Pure.
enum LineDiff {
    /// Empty when the texts are the same. Three lines of context around each change.
    static func unified(_ old: String, _ new: String, oldName: String, newName: String) -> String {
        let a = old.isEmpty ? [] : old.components(separatedBy: "\n").dropLastIfEmpty()
        let b = new.isEmpty ? [] : new.components(separatedBy: "\n").dropLastIfEmpty()
        if a == b { return "" }

        // Longest common subsequence table, from the end.
        var table = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in stride(from: a.count - 1, through: 0, by: -1) {
            for j in stride(from: b.count - 1, through: 0, by: -1) {
                table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
            }
        }
        var ops: [(Character, String)] = []
        var i = 0, j = 0
        while i < a.count || j < b.count {
            if i < a.count, j < b.count, a[i] == b[j] {
                ops.append((" ", a[i])); i += 1; j += 1
            } else if i < a.count, j == b.count || table[i + 1][j] >= table[i][j + 1] {
                // Removals come before the additions that replace them.
                ops.append(("-", a[i])); i += 1
            } else {
                ops.append(("+", b[j])); j += 1
            }
        }

        let context = 3
        let changed = ops.indices.filter { ops[$0].0 != " " }
        var ranges: [ClosedRange<Int>] = []
        for index in changed {
            let low = max(0, index - context), high = min(ops.count - 1, index + context)
            if let last = ranges.last, low <= last.upperBound + 1 {
                ranges[ranges.count - 1] = last.lowerBound...max(last.upperBound, high)
            } else {
                ranges.append(low...high)
            }
        }

        var out = "--- \(oldName)\n+++ \(newName)\n"
        for range in ranges {
            let slice = ops[range]
            let oldStart = ops[..<range.lowerBound].count { $0.0 != "+" } + 1
            let newStart = ops[..<range.lowerBound].count { $0.0 != "-" } + 1
            let oldCount = slice.count { $0.0 != "+" }
            let newCount = slice.count { $0.0 != "-" }
            out += "@@ -\(oldStart),\(oldCount) +\(newStart),\(newCount) @@\n"
            for (mark, line) in slice { out += "\(mark)\(line)\n" }
        }
        return out
    }
}

extension Array where Element == String {
    fileprivate func dropLastIfEmpty() -> [String] {
        last == "" ? Array(dropLast()) : self
    }
}
