#!/usr/bin/env python3
"""Diffloom scanner: groups a repository's uncommitted changes and flags the risky ones.

A port of the grouping and risk rules of the Diffloom Mac app. Standard library only.
It makes no network calls and only runs git commands that read. It never prints the
text of a changed line, so a secret it finds is reported as kind, file and line.
"""

import argparse
import fnmatch
import json
import os
import re
import stat
import subprocess
import sys
import tempfile

SIZE_LIMIT = 1 << 20
THRESHOLD = 3
NEAR_SECONDS = 600
LABEL_LENGTH = 60
OTHER_LABEL = "Other changes"
CONFIG_NAME = ".diffloom.json"


class ScanError(Exception):
    """Something the user can act on."""


# --- Settings -------------------------------------------------------------------------

# The field names and defaults of the app's RiskConfig (risk.json).
DEFAULTS = {
    "enabled": ["R1", "R2", "R3", "R4", "R5", "R6", "R7", "R8", "R9", "R10"],
    "sensitiveFiles": [".env*", "*.pem", "*.key", "id_rsa*", "credentials*", "secrets*"],
    "infrastructureFiles": [
        ".github/workflows/*", "Dockerfile*", "*.dockerfile", "docker-compose*.yml",
        "docker-compose*.yaml", "compose.yaml", "*.tf", "*.tfvars", "k8s/", "kubernetes/",
        "helm/", ".gitlab-ci.yml", "Jenkinsfile", ".circleci/",
    ],
    "dependencyFiles": [
        "package.json", "requirements*.txt", "Package.swift", "pyproject.toml", "Cargo.toml",
        "go.mod", "Gemfile", "Podfile", "pom.xml", "build.gradle*",
    ],
    "lockfiles": [
        "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "Cargo.lock", "Gemfile.lock",
        "Podfile.lock", "poetry.lock", "Package.resolved", "go.sum",
    ],
    "migrationFiles": [
        "migrations/", "migrate/", "schema.prisma", "schema.rb", "schema.sql",
        "schema.graphql", "*.migration.*", "V*__*.sql", "alembic/versions/*",
    ],
    "documentationFiles": ["*.md", "*.mdx", "*.txt", "*.rst"],
    "secretPatterns": [
        r"AKIA[0-9A-Z]{16}", r"\bsk-[A-Za-z0-9_-]{20,}",
        r"-----BEGIN (?:[A-Z]+ )*PRIVATE KEY",
    ],
    "skipPatterns": [
        r"\b(?:it|test|describe|context|suite)\.skip\b", r"\bx(?:it|describe|test)\s*\(",
        r"@unittest\.skip", r"\bXCTSkip", r"\.disabled\(", r"\bt\.Skip(?:f|Now)?\(",
    ],
    "skipAnywherePatterns": [r"@pytest\.mark\.skip", r"#\[ignore"],
    "assertionPatterns": [
        r"\bassert(?:[\w.]*\s*[(!]|\s+(?!=)\S)", r"\bexpect\s*\(", r"\bXCTAssert\w*",
        r"#(?:expect|require)\b",
    ],
    "destructivePatterns": [
        r"\brm\s+(?:-\w+\s+)*-(?:\w*r\w*f|\w*f\w*r)\w*", r"\brm\s+-r\s+-f\b",
        r"(?i)\bdrop\s+(?:table|database|schema)\b", r"(?i)\btruncate\s+table\b",
        r"\bchmod\s+(?:-R\s+)?0?777\b",
        r"\b(?:curl|wget)\b[^|\n]*\|\s*(?:sudo\s+)?(?:ba|z)?sh\b",
    ],
    "publishCommands": [
        "git push", "npm publish", "pnpm publish", "yarn publish", "cargo publish",
        "docker push", "terraform apply", "terraform destroy", "gh release create",
        "twine upload", "gem push",
    ],
    "moneyWords": ["payment", "billing", "price", "discount", "coupon", "checkout"],
    "lockfileLines": 100,
    "largeDeletionLines": 200,
    "largeDeletionShare": 0.4,
    "shareMinimumLines": 10,
}
PATTERN_KEYS = (
    "secretPatterns", "skipPatterns", "skipAnywherePatterns", "assertionPatterns",
    "destructivePatterns",
)


def parse_config(data):
    """The defaults with the file's fields over them. Any fault refuses the whole file."""
    try:
        found = json.loads(data.decode("utf-8-sig"))
    except ValueError:
        raise ScanError("it is not valid JSON")
    if not isinstance(found, dict):
        raise ScanError("it is not a JSON object")
    config = dict(DEFAULTS)
    for key, default in DEFAULTS.items():
        value = found.get(key)
        if value is None:
            continue
        if isinstance(default, list):
            ok = isinstance(value, list) and all(isinstance(item, str) for item in value)
        elif isinstance(value, bool) or not isinstance(value, (int, float)):
            ok = False
        elif isinstance(default, int):
            ok = value == int(value)
            value = int(value) if ok else value
        else:
            ok = True
        if not ok:
            raise ScanError('the field "%s" has the wrong type' % key)
        config[key] = value
    for key in PATTERN_KEYS:
        for pattern in config[key]:
            try:
                re.compile(pattern)
            except re.error:
                # The pattern itself is not repeated: it may hold something private.
                raise ScanError('a pattern in "%s" does not compile' % key)
    return config


def load_config(root):
    """(config, file name or None, notice or None)."""
    path = os.path.join(root, CONFIG_NAME)
    if not os.path.lexists(path):
        return dict(DEFAULTS), None, None
    try:
        with open(path, "rb") as handle:
            return parse_config(handle.read()), CONFIG_NAME, None
    except (OSError, ScanError) as error:
        why = str(error) if isinstance(error, ScanError) else "it cannot be opened"
        notice = "%s cannot be read (%s), so the usual rules apply." % (CONFIG_NAME, why)
        return dict(DEFAULTS), None, notice


# --- Git ------------------------------------------------------------------------------

# No index refresh, and none of the hooks or file watchers a repository may configure.
# --no-optional-locks alone does not stop `git diff` from rewriting the index.
SAFETY = [
    "--no-optional-locks", "-c", "core.fsmonitor=false", "-c", "core.hooksPath=/dev/null",
    "-c", "core.quotepath=false", "-c", "diff.autoRefreshIndex=false",
    "--literal-pathspecs",
]
DIFF = [
    "diff", "--no-ext-diff", "--no-textconv", "--no-color", "--no-renames",
    "--ignore-submodules=all", "--src-prefix=a/", "--dst-prefix=b/",
]


def git(arguments, cwd, allowed=(0,)):
    environment = dict(os.environ)
    for name in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_EXTERNAL_DIFF"):
        environment.pop(name, None)
    environment["GIT_OPTIONAL_LOCKS"] = "0"
    environment["GIT_TERMINAL_PROMPT"] = "0"
    try:
        result = subprocess.run(
            ["git"] + SAFETY + arguments, cwd=cwd, env=environment, stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=60)
    except FileNotFoundError:
        raise ScanError("git was not found")
    except subprocess.TimeoutExpired:
        raise ScanError("git took too long")
    if result.returncode not in allowed:
        raise ScanError("git %s failed" % arguments[0])
    return result.stdout


def locate(folder):
    if not os.path.isdir(folder):
        raise ScanError("%s is not a folder" % folder)
    try:
        out = git(["rev-parse", "--show-toplevel"], folder)
    except ScanError:
        raise ScanError("%s is not inside a git working tree" % folder)
    return out.decode("utf-8", "surrogateescape").rstrip("\n")


def base_commit(root, base):
    """(what to diff against, the name to show)."""
    if base:
        if base.startswith("-"):
            raise ScanError("a base ref cannot start with a dash")
        out = git(["rev-parse", "--verify", "-q", base + "^{commit}"], root, allowed=(0, 1, 128))
        if not out.strip():
            raise ScanError("there is no commit called %s" % base)
        return out.decode().strip(), base
    if git(["rev-parse", "--verify", "-q", "HEAD"], root, allowed=(0, 1, 128)).strip():
        return "HEAD", "HEAD"
    # No commits yet: compare against the empty tree, as the app does.
    empty = git(["hash-object", "-t", "tree", "--stdin"], root).decode().strip()
    return empty, "the empty tree (no commits yet)"


def names(arguments, root):
    out = git(arguments, root)
    return [n.decode("utf-8", "surrogateescape") for n in out.split(b"\0") if n]


class Diff:
    def __init__(self):
        self.new = False
        self.deleted = False
        self.binary = False
        # [(first new line number, [(kind, text)])], kind one of " ", "+", "-".
        self.hunks = []


def parse_diff(data):
    """git's unified diff of one file. Inside a hunk the counts say what a line is."""
    diff = Diff()
    old_left = new_left = 0
    seen = False
    for raw in data.decode("utf-8", "replace").split("\n"):
        if raw.startswith("\\"):
            continue
        if old_left > 0 or new_left > 0:
            kind = raw[:1] if raw[:1] in ("+", "-") else " "
            if kind != "+":
                old_left -= 1
            if kind != "-":
                new_left -= 1
            text = raw[1:]
            diff.hunks[-1][1].append((kind, text[:-1] if text.endswith("\r") else text))
            continue
        header = re.match(r"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@", raw)
        if header:
            old_left = int(header.group(2) if header.group(2) is not None else 1)
            new_left = int(header.group(4) if header.group(4) is not None else 1)
            diff.hunks.append((int(header.group(3)), []))
            seen = True
        elif raw.startswith("new file mode"):
            diff.new = True
            seen = True
        elif raw.startswith("deleted file mode"):
            diff.deleted = True
            seen = True
        elif raw.startswith("Binary files ") or raw == "GIT binary patch":
            diff.binary = True
            seen = True
    # A change of permissions alone is not a change of the file.
    return diff if seen else None


def decode_text(data):
    try:
        return data.decode("utf-8").replace("\r\n", "\n")
    except UnicodeDecodeError:
        return ""


def working_text(path):
    """The file as it is now. Empty when gone, not a plain file, or very large."""
    try:
        info = os.lstat(path)
        if not stat.S_ISREG(info.st_mode) or info.st_size > SIZE_LIMIT:
            return ""
        with open(path, "rb") as handle:
            return decode_text(handle.read())
    except OSError:
        return ""


def index_text(root, name):
    spec = ":" + name
    size = git(["cat-file", "-s", spec], root, allowed=(0, 128)).strip()
    if not size or int(size) > SIZE_LIMIT:
        return ""
    return decode_text(git(["cat-file", "blob", spec], root))


class File:
    def __init__(self, name, diff, text="", mtime=None, staged=False):
        self.name = name
        self.change = "added" if diff.new else "deleted" if diff.deleted else "modified"
        if diff.new and diff.deleted:  # A file that became a link, or the reverse.
            self.change = "modified"
        self.binary = diff.binary
        self.hunks = diff.hunks
        self.text = "" if diff.binary or self.change == "deleted" else text
        self.mtime = mtime
        self.staged = staged
        self.added = []  # [(line number in the file as it is now, text)]
        self.removed = []
        for number, lines in diff.hunks:
            for kind, line in lines:
                if kind == "+":
                    self.added.append((number, line))
                if kind == "-":
                    self.removed.append(line)
                else:
                    number += 1
        self.symbols = symbols(self)


def modified_time(path):
    try:
        return os.lstat(path).st_mtime
    except OSError:
        return None


def compare_with_base(root, base, name):
    """For a file taken out of the index but still on disk: the base copy against it."""
    before = git(["cat-file", "blob", "%s:%s" % (base, name)], root, allowed=(0, 128))
    with tempfile.TemporaryDirectory(prefix="diffloom-") as folder:
        copy = os.path.join(folder, "before")
        with open(copy, "wb") as handle:
            handle.write(before)
        out = git(
            DIFF + ["--no-index", "--", copy, os.path.join(root, name)], folder, allowed=(0, 1))
    return parse_diff(out)


def load_working(root, base):
    """Every file that differs between the base and the working tree, plus untracked ones."""
    tracked = names(DIFF + ["--name-only", "-z", base, "--"], root)
    untracked = names(["ls-files", "--others", "--exclude-standard", "-z"], root)
    both = set(tracked) & set(untracked)
    files = []
    for name in sorted(set(tracked) | set(untracked)):
        if name.endswith("/"):  # A repository inside this one.
            continue
        path = os.path.join(root, name)
        if name in both:
            diff = compare_with_base(root, base, name)
        elif name in untracked:
            out = git(DIFF + ["--no-index", "--", "/dev/null", name], root, allowed=(0, 1))
            diff = parse_diff(out)
        else:
            diff = parse_diff(git(DIFF + [base, "--", name], root))
        if diff is None:
            continue
        files.append(File(name, diff, working_text(path), modified_time(path)))
    return files


def load_staged(root, base):
    """What `git commit` would record. Not in the app, which reads the working tree only."""
    files = []
    for name in sorted(names(DIFF + ["--cached", "--name-only", "-z", base, "--"], root)):
        diff = parse_diff(git(DIFF + ["--cached", base, "--", name], root))
        if diff is None:
            continue
        files.append(File(name, diff, index_text(root, name), None, staged=True))
    return files


# --- Names, tests and symbols ---------------------------------------------------------

LANGUAGES = {
    "js": "javascript", "jsx": "javascript", "mjs": "javascript", "cjs": "javascript",
    "ts": "javascript", "tsx": "javascript", "py": "python", "swift": "swift",
}
TEST_FOLDERS = {"tests", "test", "__tests__", "Tests", "spec"}
ORDINARY = {"init", "main", "constructor", "body", "description", "render", "toString", "default"}
KEYWORDS = {"if", "for", "while", "switch", "catch", "function", "return", "else"}


def language(name):
    return LANGUAGES.get(os.path.splitext(name)[1][1:].lower())


def folders_of(path):
    return [part for part in path.split("/")[:-1] if part]


def stem(path):
    return os.path.splitext(path.rstrip("/").split("/")[-1])[0]


def is_in_tests(path):
    return any(folder in TEST_FOLDERS for folder in folders_of(path))


def test_subject(path):
    """The stem of the file this one tests, or None if it is not a test."""
    name = stem(path)
    kind = language(path)
    if kind == "javascript":
        for ending in (".test", ".spec"):
            if name.endswith(ending):
                return name[:-len(ending)]
        return name if "__tests__" in folders_of(path) else None
    if kind == "python":
        if name.startswith("test_"):
            return name[5:]
        return name[:-5] if name.endswith("_test") else None
    if kind == "swift":
        for ending in ("Tests", "Test"):
            if name.endswith(ending) and name != ending:
                return name[:-len(ending)]
    return None


def is_test(path):
    return test_subject(path) is not None or is_in_tests(path)


def capture(line, pattern, group=1):
    found = re.search(pattern, line)
    return found.group(group) if found else None


SWIFT_MODIFIERS = (
    r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*((?:(?:public|package|internal|private|fileprivate|open|"
    r"final|static|override|mutating|nonisolated|indirect|lazy|weak)(?:\(set\))?\s+|"
    r"class\s+(?=func|var))*)")


def definition(line, kind, inside_type):
    """(name, is a type, visible, is an extension) or None."""
    if kind == "javascript":
        if "require(" in line or "import(" in line:
            return None
        prefix = r"^\s*(?:export\s+)?(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?"
        name = capture(line, prefix + r"(?:class|interface|enum)\s+([\w$]+)")
        if name:
            return name, True, True, False
        name = (capture(line, prefix + r"(?:async\s+)?function\b\s*\*?\s*([\w$]+)")
                or capture(line, prefix + r"(?:const|let|var|type)\s+([\w$]+)")
                or capture(line, r"^\s*(?:module\.)?exports\.([\w$]+)\s*="))
        if name:
            return name, False, True, False
        method = r"^\s+(?:(?:public|static|async|get|set)\s+)*([\w$]+)\s*\([^)]*\)[^;=]*\{"
        name = capture(line, method) if inside_type else None
        if name and name not in KEYWORDS:
            return name, False, True, False
    elif kind == "python":
        name = capture(line, r"^\s*class\s+(\w+)")
        if name:
            return name, True, not name.startswith("_"), False
        name = (capture(line, r"^\s*(?:async\s+)?def\s+(\w+)")
                or capture(line, r"^([A-Za-z_]\w*)\s*(?::[^=]+)?=(?!=)"))
        if name:
            return name, False, not name.startswith("_"), False
    else:
        modifiers = capture(line, SWIFT_MODIFIERS + r"\w")
        hidden = bool(modifiers and re.search(r"\b(?:private|fileprivate)\s", modifiers))
        name = capture(line, SWIFT_MODIFIERS + r"(?:class|struct|enum|protocol|actor)\s+(\w+)", 2)
        if name:
            return name, True, not hidden, False
        name = capture(line, SWIFT_MODIFIERS + r"extension\s+(\w+)", 2)
        if name:
            return name, True, True, True
        name = capture(line, SWIFT_MODIFIERS + r"(?:func|let|var|typealias)\s+(\w+)", 2)
        if name:
            return name, False, not hidden, False
    return None


def definition_owners(lines, kind):
    """For every line, the (name, owner) definitions it is part of, judged by indentation."""
    stack = []  # (indent, name, is a type, (name, owner) if another file could use it)
    result = []
    for line in lines:
        trimmed = line.strip()
        if not trimmed:
            result.append([])
            continue
        indent = len(line) - len(line.lstrip(" \t"))
        # A closing bracket or lone brace on its own line does not end a signature.
        if not trimmed.startswith((")", "]")) and trimmed != "{":
            while stack and stack[-1][0] >= indent:
                stack.pop()
        found = definition(line, kind, bool(stack) and stack[-1][2])
        if found:
            name, is_type, visible, is_extension = found
            shared = (indent == 0 or (stack and all(item[2] for item in stack))) and visible
            owner = stack[-1][1] if stack else None
            stack.append(
                (indent, name, is_type, (name, owner) if shared and not is_extension else None))
        result.append([item[3] for item in stack if item[3]])
    return result


def used_words(text, kind):
    """The identifiers really used, and those after a dot: comments and strings blanked."""
    quoted = r'''"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*\''''
    if kind == "python":
        noise = r'''"{3}[\s\S]*?"{3}|\'{3}[\s\S]*?\'{3}|#[^\n]*|''' + quoted
    elif kind == "javascript":
        noise = r"//[^\n]*|/\*[\s\S]*?\*/|`(?:\\.|[^`\\])*`|" + quoted
    else:
        noise = r'''//[^\n]*|/\*[\s\S]*?\*/|"{3}[\s\S]*?"{3}|"(?:\\.|[^"\\\n])*"'''
    every, dotted = set(), set()
    for dot, word in re.findall(r"(\.?)([A-Za-z_$][\w$]*)", re.sub(noise, " ", text)):
        every.add(word)
        if dot:
            dotted.add(word)
    return every, dotted


def imports_in(text, kind):
    """Imported name to the module it comes from."""
    result = {}

    def add(imported, module):
        for part in re.split(r"[{},*()\n]", imported):
            words = [word for word in re.split(r"[ \t:]", part) if word]
            if words:  # "a as b" is used as b.
                result[words[-1]] = module

    if kind == "javascript":
        for pattern in (
            r"""(?:import|export)\s+(?:type\s+)?([^;'"]+?)\s+from\s+['"]([^'"]+)['"]""",
            r"""(?:const|let|var)\s+(\{[^}]*\}|[\w$]+)\s*=\s*require\(\s*['"]([^'"]+)['"]""",
        ):
            for found in re.finditer(pattern, text):
                add(found.group(1), found.group(2))
    elif kind == "python":
        pattern = r"(?m)^[ \t]*from[ \t]+([\w.]+)[ \t]+import[ \t]+(\([^)]*\)|[^\n#]+)"
        for found in re.finditer(pattern, text):
            add(found.group(2), found.group(1))
        for found in re.finditer(r"(?m)^[ \t]*import[ \t]+([\w.]+)", text):
            module = found.group(1)
            alias = re.search(
                r"(?m)^[ \t]*import[ \t]+" + re.escape(module) + r"[ \t]+as[ \t]+(\w+)", text)
            result[alias.group(1) if alias else module] = module
    return result


def exported_names(text):
    """What a JavaScript file exports, or None if it exports nothing."""
    names_found, any_found = set(), False
    for pattern in (
        r"(?m)^\s*export\s+(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?(?:async\s+)?"
        r"(?:function\s*\*?|class|const|let|var|interface|type|enum)\s+([\w$]+)",
        r"(?m)^\s*export\s*(?:type\s*)?\{([^}]*)\}",
        r"(?m)^\s*export\s+default\s+([\w$]+)\s*;?\s*$",
        r"(?:module\.)?exports\s*=\s*\{([^}]*)\}",
        r"module\.exports\s*=\s*([\w$]+)",
        r"(?:module\.)?exports\.([\w$]+)\s*=",
    ):
        for found in re.finditer(pattern, text):
            any_found = True
            names_found.update(word for word in re.split(r"[^\w$]+", found.group(1)) if word)
    return names_found if any_found else None


class Symbols:
    def __init__(self):
        self.defined, self.changed, self.words, self.dotted = set(), set(), set(), set()
        self.owners, self.imports = {}, {}
        self.is_module = False


def usable(name):
    return len(name) >= 3 and name not in ORDINARY


def symbols(file):
    result = Symbols()
    kind = language(file.name)
    if kind is None:
        return result
    owners = definition_owners(file.text.split("\n"), kind)
    for owner in owners:
        result.defined.update(name for name, _ in owner if usable(name))
    # New-file line numbers where something was added, or just before a removal.
    changed = set()
    for number, lines in file.hunks:
        for sign, _ in lines:
            if sign == "+":
                changed.add(number)
                number += 1
            elif sign == "-":
                changed.add(number - 1)
            else:
                number += 1
    for number in sorted(changed):
        if 1 <= number <= len(owners):
            for name, type_name in owners[number - 1]:
                if usable(name):
                    result.changed.add(name)
                    if type_name:
                        result.owners[name] = type_name
    result.is_module = kind == "python"
    exported = exported_names(file.text) if kind == "javascript" else None
    if exported is not None:  # A module offers only what it exports.
        result.is_module = True
        result.changed = {n for n in result.changed if n in result.owners or n in exported}
    result.words, result.dotted = used_words(file.text, kind)
    result.imports = imports_in(file.text, kind)
    return result


# --- Grouping -------------------------------------------------------------------------

def refers(module, name):
    """Whether `./coupon`, `shop.coupon` or `@/lib/coupon` can mean this file."""
    parts = [part for part in re.split(r"[/.]", module) if part]
    path = [part for part in os.path.splitext(name)[0].split("/") if part]
    if path and path[-1] in ("index", "__init__"):
        path.pop()
    written = {"js", "ts", "jsx", "tsx", "mjs", "cjs"}
    meant = [part for part in parts if part not in written]
    return (meant[-1] if meant else None) == (path[-1] if path else None)


def uses(user, symbol, source):
    if symbol in user.symbols.defined:  # A name the file defines is not the other's.
        return False
    python = language(source.name) == "python"
    imported = any(
        refers(module, source.name) or (python and name == stem(source.name))
        for name, module in user.symbols.imports.items())
    if source.symbols.is_module and not imported:
        return False
    module = user.symbols.imports.get(symbol)
    if module is not None and not imported and not refers(module, source.name):
        return False
    type_name = source.symbols.owners.get(symbol)
    if type_name is None:
        return symbol in user.symbols.words
    return symbol in user.symbols.dotted and (
        language(source.name) != "swift" or type_name in user.symbols.words)


def reference_edges(files):
    edges = []
    for source in files:
        if not source.symbols.changed or test_subject(source.name) is not None:
            continue
        for user in files:
            if user.name == source.name or language(user.name) != language(source.name):
                continue
            if is_in_tests(source.name) and not is_test(user.name):
                continue
            symbol = next(
                (s for s in sorted(source.symbols.changed) if uses(user, s, source)), None)
            if symbol:
                reason = "%s references %s from %s" % (user.name, symbol, source.name)
                edges.append((user.name, source.name, 4, reason))
    return edges


def closeness(a, b):
    def folders(path):
        return [f for f in folders_of(path) if f not in TEST_FOLDERS and f not in ("Sources", "src")]

    first, second = folders(a), folders(b)
    shared = 0
    while shared < min(len(first), len(second)) and first[shared] == second[shared]:
        shared += 1
    return shared * 100 - (len(first) - shared) - (len(second) - shared)


def test_edges(files):
    edges = []
    for test in files:
        subject = test_subject(test.name)
        if subject is None:
            continue
        candidates = [
            f for f in files
            if test_subject(f.name) is None and language(f.name) == language(test.name)
            and stem(f.name) == subject]
        if not candidates:
            continue
        best = max(closeness(f.name, test.name) for f in candidates)
        edges += [
            (test.name, f.name, 3, "%s tests %s" % (test.name, f.name))
            for f in candidates if closeness(f.name, test.name) == best]
    return edges


def folder_edges(files):
    """One folder, modified within 10 minutes. Times are the files' own, on disk."""
    edges = []
    for index, a in enumerate(files):
        for b in files[index + 1:]:
            if folders_of(a.name) != folders_of(b.name) or a.mtime is None or b.mtime is None:
                continue
            if abs(a.mtime - b.mtime) <= NEAR_SECONDS:
                reason = "%s and %s changed in one folder within 10 minutes" % (a.name, b.name)
                edges.append((a.name, b.name, 1, reason))
    return edges


def group_files(files):
    """[(label, files, reasons)]. Edges of 3 or more, added per pair, join files."""
    files = sorted(files, key=lambda f: f.name)
    edges = reference_edges(files) + test_edges(files) + folder_edges(files)
    totals = {}
    for a, b, weight, _ in edges:
        pair = frozenset((a, b))
        totals[pair] = totals.get(pair, 0) + weight
    strong = [e for e in edges if totals[frozenset((e[0], e[1]))] >= THRESHOLD]
    parent = {f.name: f.name for f in files}

    def root(name):
        while parent[name] != name:
            name = parent[name]
        return name

    for a, b, _, _ in strong:
        first, second = root(a), root(b)
        if first != second:
            parent[max(first, second)] = min(first, second)
    clusters = {}
    for file in files:
        clusters.setdefault(root(file.name), []).append(file)

    groups = []
    for members in clusters.values():
        if len(members) < 2:
            continue
        inside = {f.name for f in members}
        reasons = []
        for edge in sorted((e for e in strong if e[0] in inside), key=lambda e: (-e[2], e[3])):
            if edge[3] not in reasons:
                reasons.append(edge[3])
        label = ", ".join(f.name for f in members)[:LABEL_LENGTH].strip()
        groups.append((label, members, reasons))
    alone = [m[0] for m in clusters.values() if len(m) == 1]
    if alone:
        groups.append((OTHER_LABEL, sorted(alone, key=lambda f: f.name), []))
    return groups


# --- Risk rules -----------------------------------------------------------------------

TITLES = {
    "R1": "Sensitive file", "R2": "Secret-looking text", "R3": "Tests weakened",
    "R4": "Publishing command", "R5": "CI or infrastructure", "R6": "Dependencies",
    "R7": "Migration or schema", "R8": "Destructive pattern", "R9": "Large deletion",
    "R10": "Money-sensitive",
}
RANK = {"critical": 0, "warning": 1, "review": 2}


def path_matches(name, patterns):
    """"*" on the file name; "a/b" matches the end of the path; "x/" a folder anywhere."""
    parts = [part for part in name.split("/") if part]
    if not parts:
        return False

    def glob(pattern, text):
        return fnmatch.fnmatchcase(text.lower(), pattern.lower())

    for pattern in patterns:
        if pattern.endswith("/"):
            if any(glob(pattern[:-1], part) for part in parts[:-1]):
                return True
        elif "/" in pattern:
            if any(glob(pattern, "/".join(parts[i:])) for i in range(len(parts))):
                return True
        elif glob(pattern, parts[-1]):
            return True
    return False


def line_matches(text, patterns):
    return any(re.search(pattern, text) for pattern in patterns)


def first_added(file, patterns):
    return next((number for number, text in file.added if line_matches(text, patterns)), None)


def was_moved(file, files):
    """Whether this deleted file's lines turn up in a new one: moved, not removed."""
    if file.change != "deleted":
        return False
    gone = [line for line in file.removed if len(line.strip()) > 1]
    if not gone:
        return False
    for other in files:
        if other.change == "added":
            new = {text for _, text in other.added}
            if sum(1 for line in gone if line in new) * 5 >= len(gone) * 3:
                return True
    return False


def is_comment(line):
    text = line.strip()
    if text.startswith(("//", "/*", "*")):
        return True
    return text.startswith("#") and not text.startswith(("#expect", "#require", "#["))


def r1(file, config, files):
    if path_matches(file.name, config["sensitiveFiles"]):
        yield "critical", "Sensitive file changed", None


def r2(file, config, files):
    line = first_added(file, config["secretPatterns"])
    if line is not None:
        yield "critical", "Looks like a secret was added", line


def r3(file, config, files):
    if path_matches(file.name, config["documentationFiles"]):
        return
    test = is_test(file.name)
    if file.change == "deleted":
        # A placeholder or data file in a test folder holds no test.
        holds = test_subject(file.name) is not None or (test and language(file.name) is not None)
        if holds and not was_moved(file, files):
            yield "critical", "Test file deleted", None
        return
    skips = config["skipAnywherePatterns"] + (config["skipPatterns"] if test else [])
    added = [number for number, text in file.added if line_matches(text, skips)]
    # As many taken out as put in: a skipped test was renamed or moved.
    if len(added) > sum(1 for text in file.removed if line_matches(text, skips)):
        yield "critical", "A test was turned off", added[0]
    if test:
        def count(lines):
            return sum(
                1 for text in lines
                if not is_comment(text) and line_matches(text, config["assertionPatterns"]))

        lost = count(file.removed) - count([text for _, text in file.added])
        if lost > 0:
            noun = "assertion" if lost == 1 else "assertions"
            yield "critical", "%d %s removed from a test" % (lost, noun), None


def r5(file, config, files):
    manifest = path_matches(file.name, ["*.yml", "*.yaml"]) and any(
        text.startswith("apiVersion:") for _, text in file.added)
    if manifest or path_matches(file.name, config["infrastructureFiles"]):
        yield "warning", "CI or infrastructure file changed", None


def r6(file, config, files):
    if path_matches(file.name, config["dependencyFiles"]):
        yield "warning", "Dependencies file changed", None
        return
    size = len(file.added) + len(file.removed)
    if path_matches(file.name, config["lockfiles"]) and size >= config["lockfileLines"]:
        yield "warning", "Large lockfile change: %d lines" % size, None


def r7(file, config, files):
    if path_matches(file.name, config["migrationFiles"]):
        yield "warning", "Migration or schema file changed", None


def r8(file, config, files):
    if path_matches(file.name, config["documentationFiles"]):
        return
    line = first_added(file, config["destructivePatterns"])
    if line is not None:
        yield "warning", "Destructive command added", line


def r9(file, config, files):
    added, removed = len(file.added), len(file.removed)
    lost = removed - added
    if lost <= 0 or was_moved(file, files):
        return
    share = 0.0
    if file.change == "deleted" or file.text:
        now = len(file.text.split("\n"))
        if not file.text or file.text.endswith("\n"):
            now -= 1
        before = now - added + removed
        if before > 0 and before >= config["shareMinimumLines"]:
            share = lost / before
    if lost > config["largeDeletionLines"] or share > config["largeDeletionShare"]:
        yield "warning", "Large deletion: %d lines" % lost, None


def r10(file, config, files):
    words = [word.lower() for word in config["moneyWords"]]

    def found(text):
        low = text.lower()
        return next((word for word in words if word in low), None)

    word = found(file.name)
    if word:
        yield "review", "Money-related file: %s" % word, None
        return
    # Prose and lockfiles mention these words without handling money.
    if path_matches(file.name, config["documentationFiles"] + config["lockfiles"]):
        return
    for number, text in file.added:
        word = found(text)
        if word:
            yield "review", "Money-related change: %s" % word, number
            return
    word = next((w for w in map(found, file.removed) if w), None)
    if word:
        yield "review", "Money-related lines removed: %s" % word, None


# R4 reads the commands an agent ran. A diff holds none, so it never fires here.
RULES = (
    ("R1", r1), ("R2", r2), ("R3", r3), ("R5", r5), ("R6", r6), ("R7", r7), ("R8", r8),
    ("R9", r9), ("R10", r10),
)


def file_flags(files, config):
    flags = []
    for file in sorted(files, key=lambda f: f.name):
        for rule, check in RULES:
            if rule not in config["enabled"]:
                continue
            for severity, detail, line in check(file, config, files):
                flags.append({
                    "id": rule, "rule": TITLES[rule], "severity": severity, "detail": detail,
                    "path": file.name, "line": line, "staged": file.staged})
    return flags


def colour(flags):
    if any(flag["severity"] == "critical" for flag in flags):
        return "red"
    return "yellow" if flags else "green"


# --- Report ---------------------------------------------------------------------------

VERDICTS = {"red": "Do not push", "yellow": "Review first", "green": "Safe to commit"}


def send_back(flags, note=""):
    """The app's send-back prompt: one line per flag, then the note."""
    lines = []
    for flag in flags:
        place = " (line %d)" % flag["line"] if flag["line"] is not None else ""
        lines.append("- In %s%s: %s." % (flag["path"], place, flag["detail"]))
    if lines:
        lines.insert(0, "Please look at these points in your changes:")
    note = note.strip()
    if note:
        lines += ([""] if lines else []) + [note]
    return "\n".join(lines)


def scan(folder, base=None):
    root = locate(folder)
    config, config_file, notice = load_config(root)
    against, shown = base_commit(root, base)
    working = load_working(root, against)
    staged = load_staged(root, against)

    flags = file_flags(working, config)
    known = {(f["id"], f["path"], f["detail"]) for f in flags}
    flags += [
        f for f in file_flags(staged, config)
        if (f["id"], f["path"], f["detail"]) not in known]
    present = {f.name for f in working}
    files = working + [f for f in staged if f.name not in present]

    groups = []
    for label, members, reasons in group_files(files):
        paths = {f.name for f in members}
        own = sorted(
            (f for f in flags if f["path"] in paths),
            key=lambda f: (RANK[f["severity"]], f["path"]))
        groups.append({
            "label": label,
            "colour": colour(own),
            "files": [
                {"path": f.name, "change": f.change, "binary": f.binary, "stagedOnly": f.staged}
                for f in members],
            "reasons": reasons,
            "flags": own,
            "_latest": max((f.mtime or 0 for f in members), default=0),
        })
    # Worst first, then the most recently changed.
    order = {"red": 0, "yellow": 1, "green": 2}
    groups.sort(key=lambda g: (order[g["colour"]], -g.pop("_latest"), g["files"][0]["path"]))

    number = 0
    for group in groups:
        for flag in group["flags"]:
            number += 1
            flag["number"] = number
    every = [flag for group in groups for flag in group["flags"]]
    worst = colour(every)
    return {
        "verdict": VERDICTS[worst],
        "colour": worst,
        "base": shown,
        "changedFiles": len(files),
        "configFile": config_file,
        "notice": notice,
        "groups": groups,
        # The app ticks everything that needs action; "review carefully" notes it does not.
        "fixPrompt": send_back([f for f in every if f["severity"] != "review"]),
    }


def summary(report):
    lines = ["%s (%d changed file%s, against %s)" % (
        report["verdict"], report["changedFiles"],
        "" if report["changedFiles"] == 1 else "s", report["base"])]
    if report["notice"]:
        lines.append(report["notice"])
    if report["configFile"]:
        lines.append("Rules changed by %s." % report["configFile"])
    if not report["changedFiles"]:
        lines.append("Nothing has changed.")
    elif not any(group["flags"] for group in report["groups"]):
        lines.append("No rule fired.")
    for group in report["groups"]:
        lines.append("")
        lines.append("[%s] %s" % (group["colour"].upper(), group["label"]))
        lines.append("  files: " + ", ".join(f["path"] for f in group["files"]))
        lines += ["  why: " + reason for reason in group["reasons"]]
        for flag in group["flags"]:
            place = flag["path"] + (":%d" % flag["line"] if flag["line"] is not None else "")
            mark = " (staged)" if flag["staged"] else ""
            lines.append("  %d. %s %s %s: %s%s" % (
                flag["number"], flag["id"], flag["severity"], place, flag["detail"], mark))
    return "\n".join(lines)


def main(arguments=None):
    parser = argparse.ArgumentParser(
        description="Group a repository's uncommitted changes and flag the risky ones.")
    parser.add_argument("folder", nargs="?", default=".", help="a folder in the repository")
    parser.add_argument("--base", help="compare against this commit or branch instead of HEAD")
    parser.add_argument("--text", action="store_true", help="print a short summary, not JSON")
    parser.add_argument(
        "--prompt", metavar="NUMBERS",
        help='print the send-back prompt for these flags, as "1,3" (or "none")')
    parser.add_argument("--note", help='a note for --prompt; "-" reads it from standard input')
    options = parser.parse_args(arguments)
    try:
        report = scan(options.folder, options.base)
        if options.prompt is not None:
            every = {f["number"]: f for g in report["groups"] for f in g["flags"]}
            wanted = [] if options.prompt.strip() in ("", "none") else options.prompt.split(",")
            try:
                picked = [every[n] for n in sorted({int(word) for word in wanted})]
            except (ValueError, KeyError):
                raise ScanError("--prompt takes flag numbers from the report")
            note = sys.stdin.read() if options.note == "-" else options.note or ""
            print(send_back(picked, note))
        elif options.text:
            print(summary(report))
        else:
            print(json.dumps(report, indent=2))
    except ScanError as error:
        print("diffloom: %s" % error, file=sys.stderr)
        return 2
    except Exception as error:  # Never print a message that could carry file contents.
        print("diffloom: the scan failed (%s)" % type(error).__name__, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
