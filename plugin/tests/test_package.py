import json
import os
import subprocess
import sys
import tempfile
import unittest
import zipfile

from helpers import scan

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SKILLS = ("review", "send-back", "rules")


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


def frontmatter(text):
    head = text.split("---\n")[1]
    return dict(line.split(": ", 1) for line in head.strip().split("\n"))


class PluginTests(unittest.TestCase):
    def test_manifests(self):
        plugin = json.loads(read("plugin", ".claude-plugin", "plugin.json"))
        self.assertEqual((plugin["name"], plugin["version"]), ("diffloom", "0.1.0"))
        market = json.loads(read(".claude-plugin", "marketplace.json"))
        self.assertEqual(market["plugins"][0]["source"], "./plugin")

    def test_skills_use_only_name_and_description(self):
        for skill in SKILLS:
            with self.subTest(skill=skill):
                found = frontmatter(read("plugin", "skills", skill, "SKILL.md"))
                self.assertEqual(sorted(found), ["description", "name"])
                self.assertEqual(found["name"], skill)
                self.assertIn("Use when", json.loads(found["description"]))

    def test_the_rules_page_names_every_rule_and_setting(self):
        page = read("plugin", "skills", "rules", "SKILL.md")
        for rule, title in scan.TITLES.items():
            self.assertIn("| %s | %s |" % (rule, title), page)
        for key in scan.DEFAULTS:
            if key != "enabled":
                self.assertIn("`%s`" % key, page)
        self.assertIn('"enabled"', page)

    def test_each_zip_is_one_self_contained_skill(self):
        with tempfile.TemporaryDirectory() as folder:
            script = os.path.join(ROOT, "scripts", "package-plugin.sh")
            for _ in range(2):  # Building again replaces the archives.
                subprocess.run([script, folder], check=True, stdout=subprocess.DEVNULL)
            for skill in SKILLS:
                name = "diffloom-" + skill
                with zipfile.ZipFile(os.path.join(folder, name + ".zip")) as archive:
                    self.assertEqual(
                        sorted(archive.namelist()),
                        [name + "/LICENSE", name + "/SKILL.md", name + "/scripts/scan.py"])
                    text = archive.read(name + "/SKILL.md").decode()
                    self.assertEqual(frontmatter(text)["name"], name)
                    self.assertNotIn("CLAUDE_PLUGIN_ROOT", text)
                    self.assertIn('"SKILL_DIR/scripts/scan.py"', text)
                    archive.extractall(folder)
                scanner = os.path.join(folder, name, "scripts", "scan.py")
                subprocess.run(
                    [sys.executable, "-B", scanner, "--help"], check=True,
                    stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    unittest.main()
