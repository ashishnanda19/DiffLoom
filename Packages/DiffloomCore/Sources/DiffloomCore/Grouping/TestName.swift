import Foundation

/// Recognises test files by name. Pure.
public enum TestName {
    private static let testFolders: Set<String> = ["tests", "test", "__tests__", "Tests", "spec"]

    /// The name without folder and extension.
    public static func stem(_ path: String) -> String {
        ((path as NSString).lastPathComponent as NSString).deletingPathExtension
    }

    /// Whether the file sits in a folder meant for tests.
    public static func isInTests(_ path: String) -> Bool {
        path.split(separator: "/").dropLast().contains { testFolders.contains(String($0)) }
    }

    /// A test file, or a helper beside tests.
    public static func isTest(_ path: String) -> Bool {
        subject(path) != nil || isInTests(path)
    }

    /// The stem of the file this one tests, or nil if it is not a test.
    public static func subject(_ path: String) -> String? {
        let stem = stem(path)
        let folders = path.split(separator: "/").dropLast().map(String.init)
        switch Language(name: path) {
        case .javaScript:
            for ending in [".test", ".spec"] where stem.hasSuffix(ending) {
                return String(stem.dropLast(ending.count))
            }
            return folders.contains("__tests__") ? stem : nil
        case .python:
            if stem.hasPrefix("test_") { return String(stem.dropFirst(5)) }
            return stem.hasSuffix("_test") ? String(stem.dropLast(5)) : nil
        case .swift:
            for ending in ["Tests", "Test"] where stem.hasSuffix(ending) && stem != ending {
                return String(stem.dropLast(ending.count))
            }
            return nil
        case nil:
            return nil
        }
    }

    /// How many leading folders two files share, not counting test folders.
    static func closeness(_ a: String, _ b: String) -> Int {
        func folders(_ path: String) -> [Substring] {
            path.split(separator: "/").dropLast().filter {
                !testFolders.contains(String($0)) && $0 != "Sources" && $0 != "src"
            }
        }
        let first = folders(a)
        let second = folders(b)
        let shared = zip(first, second).prefix { $0 == $1 }.count
        // Fewer folders left over is closer.
        return shared * 100 - (first.count - shared) - (second.count - shared)
    }
}
