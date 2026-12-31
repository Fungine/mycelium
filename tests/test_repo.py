"""Checks on this repository itself."""
import json, re, subprocess, unittest
from pathlib import Path

ROOT = Path(__file__).parents[1]
PRIVATE = ROOT / ".context" / "private-words.txt"   # one name per line, never committed

def git(*args):
    done = subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, encoding="utf-8")
    if done.returncode not in (0, 1):     # 1 only means that "git grep" found nothing
        raise RuntimeError(done.stderr)
    return done.stdout

class RepositoryTest(unittest.TestCase):
    def test_every_feature_has_a_readme(self):
        folders = {name.split("/")[1] for name in git("ls-files", "features").splitlines()}
        self.assertEqual([f for f in sorted(folders) if not (ROOT / "features" / f / "README.md").exists()], [])

    def test_relative_links_resolve(self):
        broken = [f"{name} -> {link}" for name in git("ls-files", "*.md").splitlines()
                  for link in re.findall(r"\]\(([^)\s#]+)", (ROOT / name).read_text(encoding="utf-8"))
                  if not re.match(r"[a-z]+:", link) and not ((ROOT / name).parent / link).exists()]
        self.assertEqual(broken, [])

    def test_the_old_database_index_is_gone(self):
        self.assertEqual(git("grep", "-l", "-i", "neo4j", "--", "README.md", "features/code-index/README.md"), "")

    def test_no_private_names(self):
        if not PRIVATE.exists():
            self.skipTest("no list of private names on this machine")
        words = [w.strip() for w in PRIVATE.read_text(encoding="utf-8-sig").splitlines() if w.strip()]   # Windows tools may add a BOM
        self.assertTrue(words, f"{PRIVATE} is empty, so nothing was checked")
        # also inside words, because names hide in NameService, name_orders or a folder NameClient
        self.assertEqual(git("grep", "-n", "-i", "-F", *[a for w in words for a in ("-e", w)]), "")
        self.assertEqual([name for name in git("ls-files", "-z").split("\0") if any(w.lower() in name.lower() for w in words)], [])

    def test_every_plugin_is_complete(self):
        market = json.loads((ROOT / ".claude-plugin/marketplace.json").read_text(encoding="utf-8"))
        self.assertEqual(market["name"], "mycelium")
        for plugin in market["plugins"]:
            folder = ROOT / plugin["source"]
            manifest = json.loads((folder / ".claude-plugin/plugin.json").read_text(encoding="utf-8"))
            self.assertEqual((manifest["name"], folder.name), (plugin["name"], plugin["name"]))
            for skill in folder.glob("skills/*/SKILL.md"):
                head = skill.read_text(encoding="utf-8").split("---")[1]
                self.assertIn(f"name: {skill.parent.name}\n", head)
                self.assertIn("description: ", head)
