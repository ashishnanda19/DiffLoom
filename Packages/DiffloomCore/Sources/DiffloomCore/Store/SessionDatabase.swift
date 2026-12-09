import Foundation
import GRDB

public enum DatabaseFailure: Error, Equatable {
    case open(String)
    case read(String)
    case write(String)
}

/// A file one session changed, as it happened.
public struct Touch: Equatable, Sendable {
    public let sessionID: String
    public let path: String
    public let time: Date
    public let tool: String
    /// The prompt that led to it (`prompt_id`, or Codex's `turn_id`).
    public let turnID: String?
    public let oldString: String?
    public let newString: String?
    public let ranges: [NormalizedEvent.LineRange]

    public init(
        sessionID: String, path: String, time: Date, tool: String, turnID: String? = nil,
        oldString: String? = nil, newString: String? = nil, ranges: [NormalizedEvent.LineRange] = []
    ) {
        self.sessionID = sessionID
        self.path = path
        self.time = time
        self.tool = tool
        self.turnID = turnID
        self.oldString = oldString
        self.newString = newString
        self.ranges = ranges
    }
}

/// Sessions, events and file touches in SQLite.
public struct SessionDatabase: Sendable {
    let queue: DatabaseQueue

    /// Opens or creates the file, readable by this user only. Nil path: in memory.
    public init(path: String?) throws(DatabaseFailure) {
        do {
            if let path {
                if !FileManager.default.fileExists(atPath: path) {
                    _ = FileManager.default.createFile(
                        atPath: path, contents: nil, attributes: [.posixPermissions: 0o600])
                }
                queue = try DatabaseQueue(path: path)
            } else {
                queue = try DatabaseQueue()
            }
            try Self.migrator.migrate(queue)
        } catch {
            throw .open(String(describing: error))
        }
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            try db.execute(sql: """
                CREATE TABLE sessions(
                  id TEXT PRIMARY KEY, agent TEXT NOT NULL, cwd TEXT NOT NULL,
                  repoRoot TEXT, baselineCommit TEXT, startedAt DOUBLE NOT NULL,
                  endedAt DOUBLE, state TEXT NOT NULL, firstPrompt TEXT,
                  lastEventAt DOUBLE NOT NULL);
                CREATE TABLE events(
                  id INTEGER PRIMARY KEY AUTOINCREMENT, sessionId TEXT NOT NULL,
                  ts DOUBLE NOT NULL, kind TEXT NOT NULL, json BLOB NOT NULL);
                CREATE INDEX events_session ON events(sessionId);
                CREATE TABLE touches(
                  id INTEGER PRIMARY KEY AUTOINCREMENT, sessionId TEXT NOT NULL,
                  path TEXT NOT NULL, ts DOUBLE NOT NULL, tool TEXT NOT NULL,
                  oldString TEXT, newString TEXT, ranges TEXT NOT NULL);
                CREATE INDEX touches_session ON touches(sessionId);
                """)
        }
        migrator.registerMigration("v2") { db in
            try db.execute(sql: """
                ALTER TABLE sessions ADD COLUMN commonDir TEXT;
                CREATE TABLE snapshots(
                  sessionId TEXT NOT NULL, path TEXT NOT NULL, existed INTEGER NOT NULL,
                  content BLOB, PRIMARY KEY(sessionId, path));
                """)
        }
        migrator.registerMigration("v3") { db in
            try db.execute(sql: "ALTER TABLE touches ADD COLUMN turnID TEXT")
        }
        migrator.registerMigration("v4") { db in
            try db.execute(sql: "CREATE TABLE settings(key TEXT PRIMARY KEY, value DOUBLE NOT NULL)")
        }
        migrator.registerMigration("v5") { db in
            try db.execute(sql: """
                CREATE TABLE review_state(
                  path TEXT PRIMARY KEY, state TEXT NOT NULL, hash TEXT NOT NULL, at DOUBLE NOT NULL)
                """)
        }
        migrator.registerMigration("v6") { db in
            try db.execute(sql: """
                CREATE TABLE ai_review(hash TEXT PRIMARY KEY, json BLOB NOT NULL, at DOUBLE NOT NULL)
                """)
        }
        return migrator
    }

    /// Normalizes and records a raw event. False when it changes nothing.
    @discardableResult
    public func ingest(_ raw: RawEvent, now: Date) throws(DatabaseFailure) -> Bool {
        guard let event = Normalizer.normalize(raw) else { return false }
        try record(event, now: now)
        return true
    }

    /// Saves the event, any file it changed, and the session's new status.
    public func record(_ event: NormalizedEvent, now: Date) throws(DatabaseFailure) {
        do {
            let json = try JSONEncoder().encode(event)
            try queue.write { db in
                let time = event.time.timeIntervalSince1970
                try db.execute(
                    sql: "INSERT INTO events(sessionId, ts, kind, json) VALUES (?,?,?,?)",
                    arguments: [event.sessionID, time, event.event.rawValue, json])
                // Only a finished edit changed a file.
                if event.event == .postToolUse, event.tool == .edit {
                    let ranges = try JSONEncoder().encode(event.edit?.ranges ?? [])
                    for path in event.files {
                        try db.execute(
                            sql: """
                                INSERT INTO touches(sessionId, path, ts, tool, turnID, oldString,
                                  newString, ranges)
                                VALUES (?,?,?,?,?,?,?,?)
                                """,
                            arguments: [
                                event.sessionID, path, time, event.toolName ?? "", event.turnID,
                                event.edit?.old, event.edit?.new, String(decoding: ranges, as: UTF8.self),
                            ])
                    }
                }
                let current = try Self.session(db, id: event.sessionID)
                try Self.save(db, SessionTracker.reduce(current, event, now: now))
            }
        } catch {
            throw .write(String(describing: error))
        }
    }

    /// Newest activity first, with quiet sessions marked stale.
    public func sessions(now: Date) throws(DatabaseFailure) -> [Session] {
        do {
            return try queue.read { db in
                try Row.fetchAll(db, sql: "SELECT * FROM sessions ORDER BY lastEventAt DESC")
                    .compactMap(Self.session(row:))
                    .map { SessionTracker.refresh($0, now: now) }
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    public func touches(sessionID: String) throws(DatabaseFailure) -> [Touch] {
        do {
            return try queue.read { db in
                try Row.fetchAll(
                    db, sql: "SELECT * FROM touches WHERE sessionId = ? ORDER BY ts, id",
                    arguments: [sessionID]
                ).map { row in
                    let ranges: String = row["ranges"]
                    return Touch(
                        sessionID: row["sessionId"], path: row["path"],
                        time: Date(timeIntervalSince1970: row["ts"]), tool: row["tool"],
                        turnID: row["turnID"], oldString: row["oldString"], newString: row["newString"],
                        ranges: (try? JSONDecoder().decode(
                            [NormalizedEvent.LineRange].self, from: Data(ranges.utf8))) ?? [])
                }
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    /// Works every session's status out again from its events.
    public func rebuild(now: Date) throws(DatabaseFailure) {
        do {
            try queue.write { db in
                var sessions: [String: Session] = [:]
                let rows = try Row.fetchCursor(db, sql: "SELECT json FROM events ORDER BY ts, id")
                while let row = try rows.next() {
                    let json: Data = row["json"]
                    guard let event = try? JSONDecoder().decode(NormalizedEvent.self, from: json)
                    else { continue }
                    // Judged at its own time, so nothing goes stale between events.
                    sessions[event.sessionID] = SessionTracker.reduce(
                        sessions[event.sessionID], event, now: event.time)
                }
                for var session in sessions.values {
                    let stored = try Self.session(db, id: session.id)
                    session.repoRoot = stored?.repoRoot
                    session.commonDir = stored?.commonDir
                    session.baselineCommit = stored?.baselineCommit
                    try Self.save(db, SessionTracker.refresh(session, now: now))
                }
            }
        } catch {
            throw .write(String(describing: error))
        }
    }

    static func session(_ db: Database, id: String) throws -> Session? {
        try Row.fetchOne(db, sql: "SELECT * FROM sessions WHERE id = ?", arguments: [id])
            .flatMap(session(row:))
    }

    private static func session(row: Row) -> Session? {
        guard let agent = Agent(rawValue: row["agent"]),
            let state = SessionState(rawValue: row["state"])
        else { return nil }
        let ended: Double? = row["endedAt"]
        var session = Session(
            id: row["id"], agent: agent, cwd: row["cwd"], repoRoot: row["repoRoot"],
            baselineCommit: row["baselineCommit"],
            startedAt: Date(timeIntervalSince1970: row["startedAt"]),
            endedAt: ended.map(Date.init(timeIntervalSince1970:)), state: state,
            firstPrompt: row["firstPrompt"],
            lastEventAt: Date(timeIntervalSince1970: row["lastEventAt"]))
        session.commonDir = row["commonDir"]
        return session
    }

    private static func save(_ db: Database, _ session: Session) throws {
        try db.execute(
            sql: """
                INSERT OR REPLACE INTO sessions(id, agent, cwd, repoRoot, baselineCommit,
                  startedAt, endedAt, state, firstPrompt, lastEventAt, commonDir)
                VALUES (?,?,?,?,?,?,?,?,?,?,?)
                """,
            arguments: [
                session.id, session.agent.rawValue, session.cwd, session.repoRoot,
                session.baselineCommit, session.startedAt.timeIntervalSince1970,
                session.endedAt?.timeIntervalSince1970, session.state.rawValue,
                session.firstPrompt, session.lastEventAt.timeIntervalSince1970, session.commonDir,
            ])
    }
}
