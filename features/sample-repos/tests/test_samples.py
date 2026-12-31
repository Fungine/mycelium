import json, os, stat, subprocess, sys, tempfile, unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).parents[1] / "scripts"))
import samples

def git(folder, *args):
    return subprocess.run(["git", "-C", str(folder), *args], capture_output=True, text=True, check=True,
                          env={k: v for k, v in os.environ.items() if not k.startswith("GIT_")}).stdout.strip()

class CreateTest(unittest.TestCase):
    def setUp(self):
        parent = tempfile.TemporaryDirectory(prefix="with space ", ignore_cleanup_errors=True)
        self.addCleanup(parent.cleanup)
        self.target = Path(parent.name) / "samples"

    def test_every_repository_has_its_own_history(self):
        samples.create(self.target)
        for repo in samples.answer_key()["repo"]:
            folder = self.target / repo["name"]
            self.assertTrue((folder / ".git").is_dir(), folder)
            self.assertEqual(git(folder, "status", "--porcelain"), "")
            self.assertEqual(git(folder, "log", "--format=%an %s"), "Sample Sample repository")

    def test_creating_again_starts_fresh(self):
        samples.create(self.target)
        (self.target / "broken-lib" / "left-over.txt").write_text("x")
        (self.target / ".m2").mkdir()
        samples.create(self.target)
        self.assertFalse((self.target / "broken-lib" / "left-over.txt").exists())
        self.assertTrue((self.target / ".m2").exists(), "downloads are kept")

    def test_a_folder_with_other_files_is_refused(self):
        mine = self.target / "broken-lib" / "mine.txt"
        mine.parent.mkdir(parents=True)
        mine.write_text("keep me")
        with self.assertRaisesRegex(SystemExit, "wasn't made by this script"):
            samples.create(self.target)
        self.assertEqual([f for f in self.target.rglob("*") if f.is_file()], [mine])

    def test_a_link_out_of_a_sample_is_not_followed(self):
        samples.create(self.target, ["broken-lib"])
        mine, link = self.target.parent / "mine" / "read-only.txt", self.target / "broken-lib" / "link"
        mine.parent.mkdir()
        mine.write_text("mine")
        mine.chmod(stat.S_IREAD)
        if os.name == "nt":
            import _winapi
            _winapi.CreateJunction(str(mine.parent), str(link))
        else:
            link.symlink_to(mine.parent)
        samples.create(self.target, ["broken-lib"])
        self.assertFalse(link.exists())
        self.assertFalse(mine.stat().st_mode & stat.S_IWRITE)

    def test_the_developers_git_settings_change_nothing(self):
        home = self.target.parent
        for hook in (home / "hooks/pre-commit", home / "template/hooks/pre-commit"):
            hook.parent.mkdir(parents=True)
            hook.write_text("#!/bin/sh\nexit 1\n", newline="\n")
            hook.chmod(0o755)
        (home / "ignored").write_text("*.wsdl\n")
        (home / "template/info").mkdir()
        (home / "template/info/exclude").write_text("*.wsdl\n")
        (home / ".gitconfig").write_text(f"[core]\nhooksPath = {(home / 'hooks').as_posix()}\nexcludesFile = {(home / 'ignored').as_posix()}\n"
                                         f"splitIndex = true\n[init]\ntemplateDir = {(home / 'template').as_posix()}\n")
        with mock.patch.dict(os.environ, {"HOME": str(home), "XDG_CONFIG_HOME": str(home)}):
            samples.create(self.target, ["trading-api"])
        self.assertIn("quotes.wsdl", git(self.target / "trading-api", "ls-files"))
        self.assertEqual(list((self.target / "trading-api" / ".git").glob("sharedindex.*")), [])

    def test_inherited_git_variables_are_ignored(self):
        # Git sets these for hooks, and they win over "git -C folder"
        victim = self.target.parent / "victim"
        victim.mkdir()
        git(victim, "init", "-q")
        (victim / "mine.txt").write_text("mine")
        git(victim, "add", "mine.txt")
        def snapshot():
            return {f: f.read_bytes() for f in victim.rglob("*") if f.is_file()}
        before = snapshot()
        with mock.patch.dict(os.environ, {"GIT_DIR": str(victim / ".git"), "GIT_INDEX_FILE": str(victim / ".git" / "index")}):
            samples.create(self.target)
        self.assertEqual(snapshot(), before)
        self.assertEqual(git(self.target / "broken-lib", "log", "--format=%s"), "Sample repository")

class EnsureTest(unittest.TestCase):
    """When are the samples ready? Tried with three of them and a stand-in for Maven."""

    def setUp(self):
        self.target = Path(self.enterContext(tempfile.TemporaryDirectory(ignore_cleanup_errors=True))) / "samples"
        few = [repo for repo in samples.answer_key()["repo"] if repo["name"] in ("bom-platform", "util-base", "broken-lib")]
        self.enterContext(mock.patch("samples.answer_key", return_value={"repo": few}))
        self.enterContext(mock.patch("builtins.print"))
        self.maven = self.enterContext(mock.patch("samples.maven", side_effect=self.build))

    def build(self, folder, *args):
        for made in (folder / "target" / "made.txt", self.target / samples.OWN / folder.name / "made.jar"):
            made.parent.mkdir(parents=True, exist_ok=True)
            made.write_text("made")
        return subprocess.CompletedProcess(args, int(folder.name == "broken-lib"), "", "")

    def assert_ensure_builds(self, repositories):
        self.maven.reset_mock()
        samples.ensure(self.target)
        self.assertEqual(self.maven.call_count, repositories)

    def test_nothing_changed_so_nothing_is_built(self):
        self.assert_ensure_builds(3)
        self.assert_ensure_builds(0)

    def test_a_full_run_by_hand_is_not_repeated(self):
        with mock.patch("sys.argv", ["samples.py", str(self.target)]):
            self.assertEqual(samples.main(), 0)
        self.assert_ensure_builds(0)

    def test_a_partial_run_never_looks_complete(self):
        samples.ensure(self.target)
        samples.create(self.target, ["bom-platform"])
        self.assert_ensure_builds(3)

    def test_newer_samples_are_built_again(self):
        samples.ensure(self.target)
        with mock.patch("samples._digest", return_value="of a newer version"):
            self.assert_ensure_builds(3)

    def test_what_is_missing_or_replaced_is_built_again(self):
        samples.ensure(self.target)
        library = self.target / samples.OWN / "util-base" / "made.jar"
        for what, damage in {
            "a source is gone": (self.target / "util-base" / "pom.xml").unlink,
            "a build result is gone": (self.target / "util-base" / "target" / "made.txt").unlink,
            "a library is gone": library.unlink,
            "another build replaced a library": lambda: os.utime(library, (0, 0)),
            "the setting for Maven is gone": (self.target / ".mvn" / "maven.config").unlink,
        }.items():
            with self.subTest(what):
                damage()
                self.assert_ensure_builds(3)

    def test_an_edited_sample_is_never_replaced(self):
        samples.ensure(self.target)
        changed, new = self.target / "util-base" / "pom.xml", self.target / "util-base" / "Mine.java"
        changed.write_text("mine")
        with self.assertRaisesRegex(SystemExit, "pom.xml was edited"):
            samples.ensure(self.target)
        new.write_text("mine")
        with mock.patch("samples._digest", return_value="of a newer version"), self.assertRaisesRegex(SystemExit, "Mine.java was edited"):
            samples.ensure(self.target)
        self.assertEqual([changed.read_text(), new.read_text()], ["mine", "mine"])

    def test_work_that_is_only_in_git_is_never_replaced(self):
        samples.ensure(self.target)
        (self.target / "util-base" / "Mine.java").write_text("mine")
        git(self.target / "util-base", "-c", "user.name=Me", "-c", "user.email=me@example.invalid", "stash", "-q", "-u")
        with self.assertRaisesRegex(SystemExit, "was edited.*stashes"):
            samples.ensure(self.target)

    def test_somebody_may_look_with_git_at_the_same_time(self):
        samples.ensure(self.target)
        (self.target / "util-base" / ".git" / "index.lock").touch()
        self.assertNotIn("util-base/.git/index.lock", samples._files(self.target))
        with mock.patch("samples.DEFAULT", self.target):
            copy = samples.copy(self.target.parent / "copy")
        self.assertFalse((copy / "util-base" / ".git" / "index.lock").exists())
        git(self.target / "util-base", "fetch")
        self.assert_ensure_builds(0)
        (self.target / "util-base" / "index").write_text("mine")
        self.assertIn("util-base/index", samples._files(self.target))

    def test_building_a_copy_leaves_no_marker(self):
        with mock.patch("samples.DEFAULT", self.target):
            copy = samples.copy(self.target.parent / "copy")
        samples.build(copy)
        with self.assertRaisesRegex(SystemExit, "wasn't made by this script"):
            samples.create(copy)

    def test_a_failed_build_is_loud_and_tried_again(self):
        self.maven.side_effect = lambda folder, *args: subprocess.CompletedProcess(args, 1, "could not download", "")
        for _ in range(2):
            self.maven.reset_mock()
            with self.assertRaisesRegex(SystemExit, "bom-platform, util-base"):
                samples.ensure(self.target)
            self.assertEqual(self.maven.call_count, 3)

    def test_only_a_full_run_drops_the_samples_own_artifacts(self):
        samples.create(self.target)
        old, download = self.target / samples.OWN / "old-lib/old.jar", self.target / ".m2/org/other/other.jar"
        for file in (old, download):
            file.parent.mkdir(parents=True)
            file.touch()
        samples.create(self.target, ["bom-platform"])
        self.assertTrue(old.exists(), "a partial run still needs what the others built")
        samples.create(self.target)
        self.assertFalse(old.exists(), "nothing may be built against a leftover")
        self.assertTrue(download.exists(), "downloads stay")

class BuildTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.target = samples.ensure()

    def test_only_the_broken_one_fails(self):
        built = json.loads((self.target / samples.MARKER).read_text())["built"]
        self.assertEqual(built, {r["name"]: r["builds"] for r in samples.answer_key()["repo"]})

    def test_the_developers_own_repository_stays_untouched(self):
        self.assertFalse((Path.home() / ".m2/repository/com/acme/fixture").exists())
        self.assertTrue((self.target / ".m2/com/acme/fixture/bom-legacy").is_dir())

    def test_a_build_leaves_no_changes_in_git(self):
        for repo in samples.answer_key()["repo"]:
            self.assertEqual(git(self.target / repo["name"], "status", "--porcelain"), "", repo["name"])

    def test_missing_maven_is_not_a_failed_build(self):
        with mock.patch("samples.shutil.which", return_value=None):
            with self.assertRaisesRegex(SystemExit, "Maven 3.9 was not found"):
                samples.build(self.target)

    def test_what_a_copy_installs_stays_there(self):
        before = samples._files(self.target)
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
            copy = samples.copy(Path(folder) / "a copy")
            helper = copy / "util-base/src/main/java/com/acme/base/TextUtils.java"
            helper.write_text(helper.read_text().replace("text.isBlank()", "text.isEmpty()"))
            self.assertEqual(samples.maven(copy / "util-base", "install", "-DskipTests").returncode, 0)
            user = samples.maven(copy / "trading-app", "test", "-Dtest=TradeServiceTest")
            self.assertIn("blankTextIsRefused", user.stdout, "a user in the copy gets the changed library")
        self.assertEqual(samples._files(self.target), before)

    def test_every_generated_file_in_the_key_exists_once(self):
        for name, uses in samples.answer_key()["uses"].items():
            for file in uses["generated"]:
                repo, _, short = file.partition("/")
                self.assertEqual(len(list((self.target / repo).rglob(short))), 1, f"{name}: {file}")

PLANTED = set("""boms-disagree library-held-back plugin-settings-in-bom unrelated-topics dead-class named-only-in-xml
    second-text-helper import-replaces-bean circle fake-secret property-not-seen generated-code outside-contract
    java-replaces-java xml-beats-java property-in-three-places property-without-spring sql-in-domain test-through-xml
    old-xml-in-boot xml-replaces-java-in-boot property-clash-in-boot reaches-into-other-area needs-database
    relies-on-other-behaviour does-not-build old-junit4-tests tests-behind-a-profile bean-by-name-in-route
    bean-by-name-in-java bean-by-name-in-expression class-without-package-in-mapping""".split())

class AnswerKeyTest(unittest.TestCase):
    key = samples.answer_key()

    def test_every_planted_problem_is_listed(self):
        self.assertCountEqual([p["id"] for p in self.key["problem"]], PLANTED)

    def test_every_entry_points_at_exactly_one_line(self):
        for p in self.key["problem"]:
            lines = (samples.SOURCES / p["at"]).read_text(encoding="utf-8").splitlines()
            self.assertEqual(sum(p["text"] in line for line in lines), 1, p["id"])

    def test_every_named_file_exists_once(self):
        for name, uses in self.key["uses"].items():
            for file in uses["java"] + uses["xml"] + uses["by_name"] + uses["related"] + uses["by_scan"]:
                repo, _, short = file.partition("/")
                self.assertEqual(len(list((samples.SOURCES / repo).rglob(short))), 1, f"{name}: {file}")
