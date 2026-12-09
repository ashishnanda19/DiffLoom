import DiffloomCore
import SwiftUI

/// Writes the prompt that sends a group back to its agents.
struct SendBackView: View {
    let review: ReviewModel
    @State private var chosen: Set<Int> = []
    @State private var started = false
    @State private var note = ""

    var body: some View {
        if let path = review.sendBackPath, let card = review.board.card(containing: path) {
            content(card)
        } else {
            VStack(spacing: 4) {
                Text("No group chosen").font(.headline)
                Text("Open a group in the menu bar panel and press Send back.").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func content(_ card: GroupCard) -> some View {
        let flags = card.risk.flags
        let picked = flags.indices.filter(chosen.contains).map { flags[$0] }
        let prompt = SendBack.prompt(flags: picked, note: note, name: card.name)
        return Form {
            Section(card.group.label) {
                if flags.isEmpty {
                    Text("Nothing was flagged. Say what you want changed.").foregroundStyle(.secondary)
                }
                ForEach(Array(flags.enumerated()), id: \.offset) { index, flag in
                    Toggle(isOn: Binding(
                        get: { chosen.contains(index) },
                        set: { if $0 { chosen.insert(index) } else { chosen.remove(index) } })
                    ) {
                        VStack(alignment: .leading) {
                            Text(flag.message)
                            if let path = flag.path {
                                Text("\(card.name(path))\(flag.line.map { ":\($0)" } ?? "")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                TextField("Your note (optional)", text: $note, axis: .vertical)
                    .lineLimit(3...6)
            }
            Section("Prompt") {
                Text(prompt.isEmpty ? "Tick a flag or write a note." : prompt)
                    .font(.system(.callout, design: .monospaced))
                    .foregroundStyle(prompt.isEmpty ? .secondary : .primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Section {
                Button("Copy prompt") { _ = review.sendBack(card, flags: picked, note: note) }
                    .buttonStyle(.borderedProminent)
                    .disabled(prompt.isEmpty)
                ForEach(card.sessions) { session in
                    if session.agent == .claude {
                        Button("Copy and resume \(label(session)) in Terminal") {
                            _ = review.sendBack(card, flags: picked, note: note)
                            review.resume(session)
                        }
                        .disabled(prompt.isEmpty)
                        .help(session.firstPrompt ?? session.id)
                    } else {
                        Text("\(session.agent.title) in \(session.folderName): paste the copied prompt into the session.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("Terminal opens on the session; paste the prompt there. macOS asks once to let Diffloom control Terminal.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { start(flags) }
        .onChange(of: review.sendBackPath) { start(flags) }
    }

    /// What the session was asked tells sessions in one folder apart.
    private func label(_ session: Session) -> String {
        guard let line = session.firstPrompt?.split(whereSeparator: \.isNewline).first else { return session.folderName }
        return "“" + (line.count > 28 ? String(line.prefix(28)) + "…" : String(line)) + "”"
    }

    /// Everything that needs action is ticked; "review carefully" notes are not.
    private func start(_ flags: [Flag]) {
        guard !started else { return }
        started = true
        chosen = Set(flags.indices.filter { flags[$0].severity != .review })
    }
}
