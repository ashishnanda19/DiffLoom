import json
import os
import unittest

from helpers import AWS_KEY, RepoCase, key_header, scan


class RepoTests(RepoCase):
    def test_clean_repo(self):
        self.commit({"a.js": "one\n"})
        report = scan.scan(self.root)
        self.assertEqual(
            (report["verdict"], report["groups"], report["changedFiles"]),
            ("Safe to commit", [], 0))
        self.assertIn("Nothing has changed.", self.run_scanner("--text").stdout)

    def test_no_commits(self):
        self.write("coupon.js", "function applyCoupon() {}\n")
        self.write("staged.js", "const a = 1;\n")
        self.git("add", "staged.js")
        report = scan.scan(self.root)
        self.assertEqual(self.paths(report), ["coupon.js", "staged.js"])
        self.assertEqual(report["base"], "the empty tree (no commits yet)")
        self.assertEqual(self.flags(report), [("R10", "coupon.js")])

    def test_staged_unstaged_untracked_and_ignored(self):
        self.commit({"a.js": "one\n", "b.js": "one\n", ".gitignore": "ignored.env\n"})
        self.write("a.js", "two\n")
        self.git("add", "a.js")
        self.write("b.js", "two\n")
        self.write("new file.js", "three\n")
        self.write("sub/.env", "K=1\n")
        self.write("ignored.env", "K=1\n")
        report = scan.scan(self.root)
        self.assertEqual(self.paths(report), ["a.js", "b.js", "new file.js", "sub/.env"])
        self.assertEqual(self.flags(report), [("R1", "sub/.env")])
        self.assertEqual(report["verdict"], "Do not push")

    def test_a_subfolder_scans_the_whole_repository(self):
        self.commit({"sub/a.js": "one\n"})
        self.write("top.js", "x\n")
        self.assertEqual(self.paths(scan.scan(os.path.join(self.root, "sub"))), ["top.js"])

    def test_binary_content_is_skipped_but_names_still_count(self):
        self.commit({"a.js": "one\n"})
        self.write("logo.png", b"\x00\x01" + AWS_KEY.encode() + b"\nrm -rf /\n")
        self.write("tls.key", b"\x00\x01\x02")
        report = scan.scan(self.root)
        self.assertEqual(self.flags(report), [("R1", "tls.key")])
        self.assertTrue(all(f["binary"] for g in report["groups"] for f in g["files"]))

    def test_base_ref(self):
        self.commit({"a.js": "one\n"})
        self.git("checkout", "-q", "-b", "feature")
        self.commit({"checkout.js": "x\n"})
        self.assertEqual(scan.scan(self.root)["changedFiles"], 0)
        self.assertEqual(self.paths(scan.scan(self.root, "main")), ["checkout.js"])
        for bad in ("nothing", "--output=x"):
            self.assertEqual(self.run_scanner("--base=" + bad).returncode, 2)

    def test_a_moved_test_is_not_a_deleted_one(self):
        body = 'test("adds", () => {\n  assert.equal(add(1, 1), 2);\n});\n'
        self.commit({"a.test.js": body})
        self.git("mv", "a.test.js", "b.test.js")
        self.assertEqual(self.flags(scan.scan(self.root)), [])
        os.remove(os.path.join(self.root, "b.test.js"))
        self.git("add", "-A")
        self.assertIn(("R3", "a.test.js"), self.flags(scan.scan(self.root)))

    def test_removed_from_the_index_but_still_on_disk(self):
        self.commit({"a.js": "one\n"})
        self.git("rm", "-q", "--cached", "a.js")
        working = scan.load_working(self.root, "HEAD")
        self.assertEqual(working, [])
        self.assertEqual(
            [(f.name, f.change) for f in scan.load_staged(self.root, "HEAD")],
            [("a.js", "deleted")])

    def test_a_change_of_permissions_is_not_a_change(self):
        self.commit({"a.sh": "echo\n"})
        os.chmod(os.path.join(self.root, "a.sh"), 0o755)
        self.assertEqual(scan.scan(self.root)["changedFiles"], 0)

    def test_crlf_lines_are_read_one_by_one(self):
        self.commit({"a.txt": "x\n"})
        self.write("config.js", "const a = 1;\r\nconst id = '%s';\r\n" % AWS_KEY)
        report = scan.scan(self.root)
        self.assertEqual([f["line"] for g in report["groups"] for f in g["flags"]], [2])

    def test_a_secret_only_in_the_index_is_found(self):
        self.commit({"config.js": "const a = 1;\n"})
        self.write("config.js", "const a = 1;\nconst id = '%s';\n" % AWS_KEY)
        self.git("add", "config.js")
        self.write("config.js", "const a = 1;\n")
        report = scan.scan(self.root)
        flags = [f for g in report["groups"] for f in g["flags"]]
        self.assertEqual([(f["id"], f["line"], f["staged"]) for f in flags], [("R2", 2, True)])
        self.assertEqual(report["verdict"], "Do not push")
        self.assertIn("(staged)", self.run_scanner("--text").stdout)

    def test_a_flag_in_both_is_reported_once(self):
        self.commit({"a.js": "x\n"})
        self.write(".env", "K=1\n")
        self.git("add", ".env")
        self.assertEqual(self.flags(scan.scan(self.root)), [("R1", ".env")])

    def test_never_prints_the_secret(self):
        key = key_header("RSA ")
        self.commit({"a.js": "x\n"})
        self.write("config.js", "// price %s\nconst id = '%s';\n" % (AWS_KEY, AWS_KEY))
        self.write("deploy.sh", "rm -rf build # %s\n%s\n" % (AWS_KEY, key))
        self.git("add", "config.js")
        self.write(".diffloom.json", '{"secretPatterns": ["%s("]}' % AWS_KEY)
        outputs = [
            self.run_scanner(), self.run_scanner("--text"), self.run_scanner("--prompt", "1,2"),
        ]
        for result in outputs:
            self.assertEqual(result.returncode, 0)
            for text in (result.stdout, result.stderr):
                self.assertNotIn(AWS_KEY, text)
                self.assertNotIn(key, text)
        self.assertIn("R2", outputs[1].stdout)

    def test_read_only(self):
        self.commit({"a.js": "one\n", "b.js": "one\n"})
        self.write("a.js", "two\n")
        self.git("add", "a.js")
        os.utime(os.path.join(self.root, "b.js"), (1, 1))  # A stale index entry.
        self.write("c.js", "new\n")

        def state():
            with open(os.path.join(self.root, ".git", "index"), "rb") as handle:
                index = handle.read()
            listing = sorted(
                os.path.relpath(os.path.join(folder, name), self.root)
                for folder, _, names in os.walk(self.root) for name in names)
            return index, listing

        before = state()
        self.assertEqual(self.run_scanner().returncode, 0)
        self.assertEqual(state(), before)
        # A file that only looks newer is not a change.
        self.assertEqual(self.paths(scan.scan(self.root)), ["a.js", "c.js"])

    def test_config_file(self):
        self.commit({"a.js": "x\n"})
        self.write("cart.js", "const invoice = 1;\n")
        self.write(".diffloom.json", json.dumps({"moneyWords": ["invoice"], "unknown": 1}))
        report = scan.scan(self.root)
        # The settings file names the word too, so the rule reads it like any file.
        self.assertEqual(self.flags(report), [("R10", ".diffloom.json"), ("R10", "cart.js")])
        self.assertEqual((report["configFile"], report["notice"]), (".diffloom.json", None))

    def test_a_broken_config_means_the_usual_rules(self):
        self.commit({"a.js": "x\n"})
        self.write("coupon.js", "x\n")
        for broken in ("{", '{"secretPatterns": ["("]}', '{"enabled": "R1"}',
                       '{"enabled": [], "lockfileLines": 1.5}'):
            with self.subTest(broken=broken):
                self.write(".diffloom.json", broken)
                report = scan.scan(self.root)
                self.assertIn(("R10", "coupon.js"), self.flags(report))
                self.assertIn("usual rules apply", report["notice"])
                self.assertIsNone(report["configFile"])

    def test_prompt(self):
        self.commit({"a.js": "x\n"})
        self.write(".env", "K=1\n")
        self.write("coupon.js", "x\n")
        self.assertEqual(
            scan.scan(self.root)["fixPrompt"],
            "Please look at these points in your changes:\n- In .env: Sensitive file changed.")
        picked = self.run_scanner("--prompt", "2", "--note", "Keep it small.").stdout
        self.assertEqual(
            picked, "Please look at these points in your changes:\n"
            "- In coupon.js: Money-related file: coupon.\n\nKeep it small.\n")
        self.assertEqual(self.run_scanner("--prompt", "9").returncode, 2)

    def test_not_a_repository(self):
        os.rename(os.path.join(self.root, ".git"), os.path.join(self.root, "git-away"))
        result = self.run_scanner()
        self.assertEqual(result.returncode, 2)
        self.assertIn("not inside a git working tree", result.stderr)


if __name__ == "__main__":
    unittest.main()
