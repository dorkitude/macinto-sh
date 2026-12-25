import Darwin
import Foundation

/// Opt-in policy for headless / dedicated agent Macs: auto-enable ∞ on launch only when a
/// root-owned, non-group/world-writable marker file exists under a root-owned path.
///
/// Because an ordinary user process cannot write root-owned files under /Library/Application Support,
/// personal Macs keep the human-click enable boundary intact.
public enum HeadlessPolicy {
    public static let defaultMarkerPath = "/Library/Application Support/macinto/headless-auto-enable"
    public static let devMarkerPath = "/Library/Application Support/macinto/headless-auto-enable-dev"

    /// Validate stat metadata for the marker file and its parent directory: real directory and
    /// regular file (no symlinks), owned by root (uid 0), and neither group- nor world-writable.
    public static func isValid(dirMode: mode_t, dirUID: uid_t, fileMode: mode_t, fileUID: uid_t) -> Bool {
        let dirType = dirMode & S_IFMT
        let fileType = fileMode & S_IFMT
        guard dirType == S_IFDIR, fileType == S_IFREG else { return false }
        guard dirUID == 0, fileUID == 0 else { return false }
        guard (dirMode & 0o022) == 0, (fileMode & 0o022) == 0 else { return false }
        return true
    }

    /// Check whether a valid root-owned headless auto-enable marker exists on disk.
    /// Walks every ancestor up to `/` to prevent symlink or writable-directory swaps.
    public static func isEnabled(markerPath: String = defaultMarkerPath) -> Bool {
        guard markerPath.hasPrefix("/") else { return false }
        var fileStat = stat()
        guard lstat(markerPath, &fileStat) == 0 else { return false }
        let parentURL = URL(fileURLWithPath: markerPath).deletingLastPathComponent()
        var dirStat = stat()
        guard lstat(parentURL.path, &dirStat) == 0 else { return false }
        guard isValid(dirMode: dirStat.st_mode, dirUID: dirStat.st_uid,
                      fileMode: fileStat.st_mode, fileUID: fileStat.st_uid) else { return false }

        var cur = parentURL.deletingLastPathComponent()
        while cur.path != "/" && !cur.path.isEmpty {
            var st = stat()
            guard lstat(cur.path, &st) == 0 else { return false }
            guard (st.st_mode & S_IFMT) == S_IFDIR, st.st_uid == 0, (st.st_mode & 0o022) == 0 else {
                return false
            }
            let next = cur.deletingLastPathComponent()
            if next.path == cur.path { break }
            cur = next
        }
        return true
    }
}
