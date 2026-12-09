import AppKit
import DiffloomCore
import Foundation

/// What the buttons do. The work itself is in Core; this asks, runs it off the main
/// thread and tells the user.
extension ReviewModel {
    /// An error in the words Core gave it.
    nonisolated static func describe(_ error: any Error) -> String {
        "\(error)"
    }

    // MARK: Approve

    func setState(_ state: ReviewState, files: [ReviewFile]) {
        guard let actions else { return }
        actionQueue.async { [weak self] in
            do {
                try actions.set(state, files: files, now: Date())
            } catch {
                self?.logger.error("set state: \(String(describing: error), privacy: .private)")
            }
            Task { @MainActor in self?.refresh() }
        }
    }

    /// Approve, or take the approval back.
    func toggleApproval(_ file: ReviewFile, now state: ReviewState) {
        setState(state == .approved ? .unreviewed : .approved, files: [file])
    }

    func toggleApproval(_ card: GroupCard) {
        setState(card.isApproved ? .unreviewed : .approved, files: card.group.files)
    }

    // MARK: Revert

    /// Plans, asks (with the backup already made), then changes the file.
    func revert(_ file: ReviewFile, hunk: Hunk? = nil, in card: GroupCard) {
        guard let actions else { return }
        let owners = card.sessions
        actionQueue.async { [weak self] in
            do {
                let plan = try actions.plan(file, hunk: hunk, owners: owners)
                let backup = try actions.prepare(plan, now: Date())
                let commands = actions.restoreCommands(backup)
                let folder = actions.folder(backup).path
                Task { @MainActor in
                    self?.confirm(plan, backup: backup, folder: folder, commands: commands)
                }
            } catch let error as RevertError {
                Task { @MainActor in Alerts.inform("Cannot revert", error.description) }
            } catch {
                Task { @MainActor in Alerts.inform("Cannot revert", "\(error)") }
            }
        }
    }

    private func confirm(_ plan: RevertPlan, backup: Backup, folder: String, commands: [String]) {
        guard let actions else { return }
        let names = plan.names.joined(separator: ", ")
        let yes = Alerts.confirm(
            "Revert \(names)?",
            "\(plan.summary)\n\nA copy of the file is saved first, in:\n\(folder)\n\n\"Undo last revert\" puts it back. By hand:",
            details: commands.joined(separator: "\n"), button: "Revert", destructive: true)
        guard yes else {
            actionQueue.async { actions.cancel(backup) }
            return
        }
        actionQueue.async { [weak self] in
            do {
                _ = try actions.perform(plan, backup: backup, now: Date())
                Task { @MainActor in
                    self?.message = "Reverted \(names). \"Undo last revert\" puts it back."
                    self?.refresh()
                }
            } catch {
                let why = Self.describe(error)
                Task { @MainActor in
                    Alerts.inform("The revert did not happen", why)
                    self?.refresh()
                }
            }
        }
    }

    func undoLast() {
        guard let actions, let backup = lastRevert else { return }
        let names = backup.entries.map { ($0.path as NSString).lastPathComponent }.joined(separator: ", ")
        guard Alerts.confirm(
            "Undo the last revert?", "This puts \(names) back as it was before that revert.",
            button: "Undo")
        else { return }
        actionQueue.async { [weak self] in
            do {
                _ = try actions.undo()
                Task { @MainActor in
                    self?.message = "Put \(names) back."
                    self?.refresh()
                }
            } catch {
                let why = Self.describe(error)
                Task { @MainActor in
                    Alerts.inform("Could not undo", why)
                    self?.refresh()
                }
            }
        }
    }

    // MARK: Editor

    func openInEditor(_ path: String, line: Int?) {
        let template = UserDefaults.standard.string(forKey: "editorCommand") ?? EditorCommand.standard
        actionQueue.async {
            do {
                try EditorCommand.open(template, path: path, line: line)
            } catch {
                let why = Self.describe(error)
                Task { @MainActor in Alerts.inform("Could not open the editor", why) }
            }
        }
    }

    // MARK: Send back

    /// Copies the prompt, and marks the files named in it (or the whole group) as sent back.
    func sendBack(_ card: GroupCard, flags: [Flag], note: String) -> String {
        let text = SendBack.prompt(flags: flags, note: note, name: card.name)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        let paths = Set(flags.compactMap(\.path))
        let files = paths.isEmpty ? card.group.files : card.group.files.filter { paths.contains($0.path) }
        setState(.sentBack, files: files)
        message = "Copied the prompt for \(card.group.label)."
        return text
    }

    /// Opens Terminal on a Claude Code session. Terminal asks permission the first time.
    func resume(_ session: Session) {
        let source = ResumeScript.appleScript(cwd: session.cwd, sessionID: session.id)
        var problem: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&problem)
        if let problem {
            Alerts.inform(
                "Could not open Terminal",
                (problem[NSAppleScript.errorMessage] as? String) ?? "Allow Diffloom to control Terminal in System Settings, under Privacy & Security, Automation.")
        }
    }
}
