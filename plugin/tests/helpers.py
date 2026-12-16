import os
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts")
sys.path.insert(0, SCRIPTS)
sys.dont_write_bytecode = True

import scan  # noqa: E402

SCANNER = os.path.join(SCRIPTS, "scan.py")

# Assembled from pieces, so the repository holds nothing that looks like a key.
AWS_KEY = "AKIA" + "ABCDEFGHIJKLMNOP"
SK_KEY = "sk-" + "proj-abcdefghijklmnopqrstuvwx"


def key_header(kind=""):
    return "-----BEGIN " + kind + "PRIVATE " + "KEY-----"


def make_file(name, added=(), removed=(), change="modified", text=None, mtime=0, hunks=True):
    """A changed file built directly, as `riskFile` does in the app's tests."""
    diff = scan.Diff()
    diff.new, diff.deleted = change == "added", change == "deleted"
    lines = [("-", line) for line in removed] + [("+", line) for line in added]
    if lines and hunks:
        diff.hunks = [(1, lines)]
    return scan.File(name, diff, "\n".join(added) if text is None else text, mtime)


def source(name, text="", mtime=0, changed=True):
    """A file whose whole text is new (unless `changed` is false), as `reviewFile` does."""
    added = text.split("\n") if text and changed else []
    diff = scan.Diff()
    if added:
        diff.hunks = [(1, [("+", line) for line in added])]
    return scan.File(name, diff, text, mtime)


def fired(files, config=None):
    return scan.file_flags(files, config or scan.DEFAULTS)


class RepoCase(unittest.TestCase):
    """A small temporary git repository."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = os.path.realpath(folder.name)
        self.git("init", "-q", "-b", "main")

    def git(self, *arguments):
        environment = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull)
        return subprocess.run(
            ["git", "-c", "user.name=T", "-c", "user.email=t@example.com",
             "-c", "commit.gpgsign=false"] + list(arguments),
            cwd=self.root, env=environment, check=True, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE).stdout

    def write(self, name, content):
        path = os.path.join(self.root, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as handle:
            handle.write(content if isinstance(content, bytes) else content.encode())

    def commit(self, files):
        for name, content in files.items():
            self.write(name, content)
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "c")

    def run_scanner(self, *arguments):
        return subprocess.run(
            [sys.executable, "-B", SCANNER, self.root] + list(arguments),
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True,
            input="", timeout=60)

    def flags(self, report):
        return [(f["id"], f["path"]) for g in report["groups"] for f in g["flags"]]

    def paths(self, report):
        return sorted(f["path"] for g in report["groups"] for f in g["files"])
