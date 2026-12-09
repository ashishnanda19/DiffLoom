import Foundation

public enum RiskConfigError: Error, Equatable {
    case unreadable(String)
    case badPattern(String)
}

/// Which rules run and what they look for. Every field has a default, so a JSON file
/// only needs to say what differs.
public struct RiskConfig: Equatable, Sendable, Codable {
    public var enabled = (1...10).map { "R\($0)" }

    // Path patterns: "*" wildcards on the file name; "a/b" matches the end of the path;
    // "name/" matches a folder anywhere.
    public var sensitiveFiles = [".env*", "*.pem", "*.key", "id_rsa*", "credentials*", "secrets*"]
    public var infrastructureFiles = [
        ".github/workflows/*", "Dockerfile*", "*.dockerfile", "docker-compose*.yml",
        "docker-compose*.yaml", "compose.yaml", "*.tf", "*.tfvars", "k8s/", "kubernetes/", "helm/",
        ".gitlab-ci.yml", "Jenkinsfile", ".circleci/",
    ]
    public var dependencyFiles = [
        "package.json", "requirements*.txt", "Package.swift", "pyproject.toml", "Cargo.toml",
        "go.mod", "Gemfile", "Podfile", "pom.xml", "build.gradle*",
    ]
    public var lockfiles = [
        "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "Cargo.lock", "Gemfile.lock",
        "Podfile.lock", "poetry.lock", "Package.resolved", "go.sum",
    ]
    public var migrationFiles = [
        "migrations/", "migrate/", "schema.prisma", "schema.rb", "schema.sql", "schema.graphql",
        "*.migration.*", "V*__*.sql", "alembic/versions/*",
    ]
    public var documentationFiles = ["*.md", "*.mdx", "*.txt", "*.rst"]

    // Regular expressions, tried on added and removed lines.
    public var secretPatterns = [
        #"AKIA[0-9A-Z]{16}"#, #"\bsk-[A-Za-z0-9_-]{20,}"#, #"-----BEGIN (?:[A-Z]+ )*PRIVATE KEY"#,
    ]
    /// Turn a test off. These count in test files.
    public var skipPatterns = [
        #"\b(?:it|test|describe|context|suite)\.skip\b"#, #"\bx(?:it|describe|test)\s*\("#,
        #"@unittest\.skip"#, #"\bXCTSkip"#, #"\.disabled\("#, #"\bt\.Skip(?:f|Now)?\("#,
    ]
    /// These also count outside test files, where some languages keep tests.
    public var skipAnywherePatterns = [#"@pytest\.mark\.skip"#, #"#\[ignore"#]
    public var assertionPatterns = [
        #"\bassert(?:[\w.]*\s*[(!]|\s+(?!=)\S)"#, #"\bexpect\s*\("#, #"\bXCTAssert\w*"#,
        #"#(?:expect|require)\b"#,
    ]
    public var destructivePatterns = [
        #"\brm\s+(?:-\w+\s+)*-(?:\w*r\w*f|\w*f\w*r)\w*"#, #"\brm\s+-r\s+-f\b"#,
        #"(?i)\bdrop\s+(?:table|database|schema)\b"#, #"(?i)\btruncate\s+table\b"#,
        #"\bchmod\s+(?:-R\s+)?0?777\b"#,
        #"\b(?:curl|wget)\b[^|\n]*\|\s*(?:sudo\s+)?(?:ba|z)?sh\b"#,
    ]

    public var publishCommands = [
        "git push", "npm publish", "pnpm publish", "yarn publish", "cargo publish", "docker push",
        "terraform apply", "terraform destroy", "gh release create", "twine upload", "gem push",
    ]
    public var moneyWords = ["payment", "billing", "price", "discount", "coupon", "checkout"]

    public var lockfileLines = 100
    public var largeDeletionLines = 200
    public var largeDeletionShare = 0.4
    /// Shorter files are not judged by share.
    public var shareMinimumLines = 10

    public init() {}

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case enabled, sensitiveFiles, infrastructureFiles, dependencyFiles, lockfiles
        case migrationFiles, documentationFiles, secretPatterns, skipPatterns, skipAnywherePatterns
        case assertionPatterns, destructivePatterns, publishCommands, moneyWords, lockfileLines
        case largeDeletionLines, largeDeletionShare, shareMinimumLines
    }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ value: inout T) throws {
            if let found = try box.decodeIfPresent(T.self, forKey: key) { value = found }
        }
        try read(.enabled, &enabled)
        try read(.sensitiveFiles, &sensitiveFiles)
        try read(.infrastructureFiles, &infrastructureFiles)
        try read(.dependencyFiles, &dependencyFiles)
        try read(.lockfiles, &lockfiles)
        try read(.migrationFiles, &migrationFiles)
        try read(.documentationFiles, &documentationFiles)
        try read(.secretPatterns, &secretPatterns)
        try read(.skipPatterns, &skipPatterns)
        try read(.skipAnywherePatterns, &skipAnywherePatterns)
        try read(.assertionPatterns, &assertionPatterns)
        try read(.destructivePatterns, &destructivePatterns)
        try read(.publishCommands, &publishCommands)
        try read(.moneyWords, &moneyWords)
        try read(.lockfileLines, &lockfileLines)
        try read(.largeDeletionLines, &largeDeletionLines)
        try read(.largeDeletionShare, &largeDeletionShare)
        try read(.shareMinimumLines, &shareMinimumLines)
    }

    /// Reads a JSON file's contents, refusing patterns that do not compile.
    public static func parse(_ data: Data) throws(RiskConfigError) -> RiskConfig {
        let config: RiskConfig
        do {
            config = try JSONDecoder().decode(RiskConfig.self, from: data)
        } catch {
            throw .unreadable(String(describing: error))
        }
        let patterns =
            config.secretPatterns + config.skipPatterns + config.skipAnywherePatterns
            + config.assertionPatterns + config.destructivePatterns
        for pattern in patterns where (try? NSRegularExpression(pattern: pattern)) == nil {
            throw .badPattern(pattern)
        }
        return config
    }
}
