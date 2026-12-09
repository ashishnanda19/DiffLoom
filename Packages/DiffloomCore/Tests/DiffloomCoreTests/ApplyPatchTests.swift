import Foundation
import Testing

@testable import DiffloomCore

@Suite("apply_patch parser")
struct ApplyPatchTests {
    let cwd = "/Users/dev/shop"

    struct Row: Sendable {
        let about: String
        let patch: String
        let files: [String]
    }

    @Test("files named in the headers", arguments: [
        Row(about: "update", patch: "*** Begin Patch\n*** Update File: a.js\n@@\n-x\n+y\n*** End Patch",
            files: ["/Users/dev/shop/a.js"]),
        Row(about: "add", patch: "*** Begin Patch\n*** Add File: src/new.js\n+hi\n*** End Patch",
            files: ["/Users/dev/shop/src/new.js"]),
        Row(about: "delete", patch: "*** Begin Patch\n*** Delete File: old.js\n*** End Patch",
            files: ["/Users/dev/shop/old.js"]),
        Row(about: "move lists both names",
            patch: "*** Begin Patch\n*** Update File: a.md\n*** Move to: b.md\n@@\n+x\n*** End Patch",
            files: ["/Users/dev/shop/a.md", "/Users/dev/shop/b.md"]),
        Row(about: "several files, in order, once each",
            patch: "*** Begin Patch\n*** Update File: b.js\n@@\n+1\n*** Add File: a.js\n+2\n*** Update File: b.js\n@@\n+3\n*** End Patch",
            files: ["/Users/dev/shop/b.js", "/Users/dev/shop/a.js"]),
        Row(about: "names with spaces", patch: "*** Update File: my file.js\n@@\n+x",
            files: ["/Users/dev/shop/my file.js"]),
        Row(about: "absolute paths stay", patch: "*** Update File: /elsewhere/a.js\n@@\n+x",
            files: ["/elsewhere/a.js"]),
        Row(about: "./ and .. are tidied", patch: "*** Add File: ./a/../b.js\n+x",
            files: ["/Users/dev/shop/b.js"]),
        Row(about: "Windows line ends", patch: "*** Update File: a.js\r\n@@\r\n+x\r\n",
            files: ["/Users/dev/shop/a.js"]),
        Row(about: "a content line that looks like a header is not one",
            patch: "*** Update File: a.js\n@@\n+*** Add File: fake.js\n-*** Delete File: fake2.js\n *** Update File: fake3.js",
            files: ["/Users/dev/shop/a.js"]),
        Row(about: "a Move after an add is ignored", patch: "*** Add File: a.js\n*** Move to: b.js\n+x",
            files: ["/Users/dev/shop/a.js"]),
        Row(about: "an empty name is ignored", patch: "*** Add File: \n+x", files: []),
        Row(about: "no headers", patch: "just text", files: []),
        Row(about: "empty", patch: "", files: []),
    ])
    func files(row: Row) {
        #expect(ApplyPatch.files(row.patch, cwd: cwd) == row.files, "\(row.about)")
    }

    @Test("changes keep the kind and the rename")
    func changes() {
        let patch = """
            *** Begin Patch
            *** Update File: coupon.js
            @@
            +// reviewed
            *** Add File: notes.txt
            +hello
            *** Delete File: hello.txt
            *** Update File: README.md
            *** Move to: GUIDE.md
            @@
            +# marker
            *** End Patch
            """
        #expect(ApplyPatch.changes(patch) == [
            .init(kind: .update, path: "coupon.js", movedTo: nil),
            .init(kind: .add, path: "notes.txt", movedTo: nil),
            .init(kind: .delete, path: "hello.txt", movedTo: nil),
            .init(kind: .update, path: "README.md", movedTo: "GUIDE.md"),
        ])
    }
}
