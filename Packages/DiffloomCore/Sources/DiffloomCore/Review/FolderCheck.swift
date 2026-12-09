import Foundation

/// Whether a session's folder is still there. A deleted repository or worktree leaves its
/// sessions behind; the app says so instead of failing.
public enum FolderCheck {
    public static func exists(_ path: String) -> Bool {
        var isFolder: ObjCBool = false
        return !path.isEmpty && FileManager.default.fileExists(atPath: path, isDirectory: &isFolder)
            && isFolder.boolValue
    }
}
