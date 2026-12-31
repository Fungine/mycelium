import os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path
from unittest import mock

SCRIPT = Path(__file__).parents[1] / "scripts" / "adrcheck.py"
RECORD = """---
status: accepted
date: 2026-12-27
decision-makers: the team
revisit-when: totals need more than one currency
review-by: 2999-06-30
---
# Keep SQL out of the shop domain

## Decision
We will reach the database only through repositories.
"""
# no GIT_* of the caller (set in hooks), and nothing that would hide an encoding error of the script
ENV = {k: v for k, v in os.environ.items() if not k.upper().startswith("GIT_") and k not in ("PYTHONUTF8", "PYTHONIOENCODING")}
ENV |= {f"GIT_{who}_{what}": value for who in ("AUTHOR", "COMMITTER")
        for what, value in (("NAME", "Sample"), ("EMAIL", "sample@example.invalid"))}

class AdrCheckTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = Path(temp.name)
        self.git("init", "-q", "-b", "main")
        # as in samples.py: the developer's own hooks, signing and ignore rules must not matter
        for key, value in (("core.autocrlf", "false"), ("commit.gpgsign", "false"),
                           ("core.hooksPath", "/dev/null"), ("core.excludesFile", ""),
                           ("core.quotepath", "true")):   # or the umlaut test would pass without "-z"
            self.git("config", key, value)
        (self.repo / ".git" / "info").mkdir(exist_ok=True)
        (self.repo / ".git" / "info" / "exclude").write_text("", encoding="utf-8")
        self.write("0001-shop.md", RECORD)
        self.commit()

    def git(self, *args):
        subprocess.run(["git", "-C", str(self.repo), *args], env=ENV, check=True)

    def commit(self):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "Records")

    def write(self, name, text, encoding="utf-8"):
        path = self.repo / "docs" / "adr" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding=encoding)

    def check(self, code, *expected, base="main", folder=".", env={}):
        done = subprocess.run([sys.executable, str(SCRIPT), base], cwd=self.repo / folder, env=ENV | env,
                              capture_output=True, text=True, encoding="utf-8")
        output = done.stdout + done.stderr
        self.assertEqual(done.returncode, code, output)
        for text in expected:
            self.assertIn(text, output)

    def test_an_accepted_record_passes(self):
        self.check(0, "1 records, 0 problems")

    def test_an_open_proposal_fails(self):
        self.write("0002-new.md", RECORD.replace("status: accepted", "status: proposed"))
        self.check(1, "still waits for a person's decision")

    def test_a_rewritten_record_fails(self):
        self.write("0001-shop.md", RECORD.replace("only through", "also without"))
        self.check(1, "a decided record was rewritten")

    def test_a_change_anywhere_in_the_header_is_a_rewrite(self):
        line = "revisit-when: totals need more than one currency\n"
        wrapped = RECORD.replace(line, "revisit-when: totals need\n  more than one currency\n")
        for case, before, after in (
                ("wrapped value", wrapped, wrapped.replace("more than", "fewer than")),
                ("second field above", RECORD, RECORD.replace(line, "revisit-when: never\n" + line)),
                ("line without a colon", RECORD, RECORD.replace(line, line + "  or never\n"))):
            with self.subTest(case):
                self.write("0001-shop.md", before)
                self.git("add", "-A")
                self.git("commit", "-q", "--allow-empty", "-m", case)
                self.write("0001-shop.md", after)
                self.check(1, "a decided record was rewritten")

    def test_a_deleted_record_fails(self):
        (self.repo / "docs/adr/0001-shop.md").unlink()
        self.check(1, "0001-shop.md: was deleted")

    def test_a_file_in_a_subfolder_is_no_record(self):
        self.write("old/0001-title.md", RECORD)
        self.commit()
        self.check(0, "1 records, 0 problems")

    def test_a_byte_order_mark_changes_nothing(self):
        self.write("0001-shop.md", RECORD, encoding="utf-8-sig")
        self.check(0, "1 records, 0 problems")

    def test_a_call_from_below_finds_the_same(self):
        self.write("0002-new.md", RECORD.replace("status: accepted", "status: proposed"))
        (self.repo / "src" / "main").mkdir(parents=True)
        self.check(1, "2 records, 1 problems", folder="src/main")

    def test_a_name_with_an_umlaut_hides_nothing(self):
        (self.repo / "docs/adr/0001-shop.md").rename(self.repo / "docs/adr/0001-überblick.md")
        self.commit()
        self.write("0001-überblick.md", RECORD.replace("only through", "also without"))
        self.check(1, "a decided record was rewritten")

    def test_a_date_that_nobody_can_sort_fails(self):
        for date in ("30.06.2027", "20270630", "2027-02-30"):
            with self.subTest(date):
                self.write("0001-shop.md", RECORD.replace("2999-06-30", date))
                self.check(1, "'review-by' is not a date like 2027-06-30", "1 problems, 0 to revisit")

    def test_an_unknown_branch_is_never_all_well(self):
        self.check(1, "can't tell", "git merge-base nope HEAD failed", base="nope")

    def test_git_variables_of_the_caller_do_not_count(self):
        self.check(0, "1 records, 0 problems", env={"GIT_DIR": str(self.repo / "elsewhere")})

    @unittest.skipUnless(os.name == "nt", "only Windows also looks in the current folder")
    def test_a_git_in_the_current_folder_is_not_started(self):
        shutil.copy(shutil.which("where"), self.repo / "git.exe")   # any other program
        with mock.patch.dict(ENV):
            ENV.pop("NODEFAULTCURRENTDIRECTORYINEXEPATH", None)   # some agents set it for their commands
            self.check(0, "1 records, 0 problems")

    def test_a_cyrillic_name_is_printed(self):
        self.write("0002-обзор.md", RECORD.replace("status: accepted", "status: proposed"))
        self.check(1, "0002-обзор.md: still waits")

    def test_a_rewritten_record_that_is_not_utf_8_fails(self):
        self.write("0001-shop.md", RECORD + "Prüfung\n", encoding="cp1252")
        self.commit()
        self.write("0001-shop.md", RECORD + "Pröfung\n", encoding="cp1252")
        self.check(1, "a decided record was rewritten")

if __name__ == "__main__":
    unittest.main()
