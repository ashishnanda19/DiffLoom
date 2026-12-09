import Foundation

extension RiskConfig {
    /// The user's `risk.json`, or the defaults when there is none.
    public static func load(from url: URL) throws(RiskConfigError) -> RiskConfig {
        guard FileManager.default.fileExists(atPath: url.path) else { return RiskConfig() }
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw .unreadable(url.path)
        }
        return try parse(data)
    }
}
