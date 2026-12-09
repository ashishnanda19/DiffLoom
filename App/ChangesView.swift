import SwiftUI

/// Debug window: the selected session's changed files and diffs, as plain text.
struct ChangesView: View {
    let model: CaptureModel

    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            Text(model.changes)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .fixedSize()
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .defaultScrollAnchor(.topLeading)
        .toolbar {
            Button("Refresh") { model.loadChanges() }
        }
        .frame(minWidth: 460, minHeight: 260)
    }
}
