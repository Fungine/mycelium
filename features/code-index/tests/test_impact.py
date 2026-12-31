import os, re, shutil, subprocess, sys, tempfile, time, unittest
from pathlib import Path
from unittest import mock

FEATURE = Path(__file__).resolve().parents[1]
SCRIPT = FEATURE / "skills" / "impact" / "scripts" / "impact.py"
sys.path[:0] = [str(SCRIPT.parent), str(FEATURE.parent / "sample-repos" / "scripts")]
import impact, samples

STALE = ('not compiled since the last change: {}. Run "mvn test-compile" there and ask again. '
         'What stays after a build without errors is left out by it')
DAMAGED = 'damaged, or compiled with errors: {}. Run "mvn clean test-compile" there and ask again'
END = ("Not looked for: files other than Java, XML, properties and YAML, beans used only by their name, "
       "short class names in Hibernate mapping files, classes found only by a component scan, names built at run time.\n"
       "If a listed class extends or implements this one, ask for it too: calls through it aren't listed. "
       "Only the repositories in company.toml are searched, each as it was last compiled, with the library versions of that time.\n")
BROKEN = {"broken-lib": STALE.format("src/main/java/com/acme/broken/Broken.java")}   # this sample never compiles

def javac(out, sources, *classpath):
    home = os.environ.get("JAVA_HOME")
    program = (home and shutil.which("javac", path=os.path.join(home, "bin"))) or shutil.which("javac")
    subprocess.run([program, "-g", "-encoding", "utf-8", "-d", str(out), "-cp", os.pathsep.join(map(str, [out, *classpath])),
                    *map(str, sources)], check=True)

def class_file(name, descriptor="()V", source=None):
    """The bytes of a class without members, for what javac can't write."""
    def two(number):
        return number.to_bytes(2, "big")
    texts = [name, descriptor, "SourceFile", source or ""]
    entry = lambda value: b"\x01" + two(len(value)) + value.encode()
    pool = entry(texts[0]) + b"\x07" + two(1) + b"".join(map(entry, texts[1:]))
    attributes = two(1) + two(4) + two(0) + two(2) + two(5) if source else two(0)
    return (b"\xca\xfe\xba\xbe" + bytes(4) + two(6) + pool
            + two(0x21) + two(2) + bytes(8) + attributes)   # flags, this class, no parent, interfaces or members

def git(folder, *args):
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    subprocess.run(["git", "-C", str(folder), "-c", "core.excludesFile=", *args], check=True, env=env, capture_output=True)

# runs a script and names what it changes, starts and connects to
WATCH = """
import os, runpy, sys
CHANGES = {"os." + name for name in ("remove", "rename", "mkdir", "rmdir", "truncate", "chmod", "chown", "utime", "link", "symlink",
                                     "system", "startfile", "exec", "spawn", "fork", "forkpty")}
def watch(event, args):
    if (event == "open" and (set(str(args[1])) & set("wax+") or (args[2] or 0) & (os.O_WRONLY | os.O_RDWR | os.O_CREAT))
            or event in CHANGES or event.split(".")[0] in ("shutil", "socket", "urllib", "winreg")):
        print(event, args, file=sys.stderr)
    elif event in ("subprocess.Popen", "os.posix_spawn"):   # on Linux, the first can lead to the second
        command = args[1].split() if isinstance(args[1], str) else args[1]
        print("started", command[0], next(word for word in command if word in ("rev-parse", "ls-files")), file=sys.stderr)
sys.addaudithook(watch)
sys.argv = sys.argv[1:]
runpy.run_path(sys.argv[0], run_name="__main__")
"""

class ImpactTest(unittest.TestCase):
    key = samples.answer_key()

    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        cls.addClassCleanup(folder.cleanup)
        cls.root = samples.copy(Path(folder.name) / "work")
        names = [r["name"] for r in cls.key["repo"]]
        (cls.root / "company.toml").write_text("\n".join(f'[[repo]]\nname = "{n}"' for n in names))

    def files(self, answer, kind):
        return sorted({f"{u.repo}/{Path(u.file).name}" for u in answer.uses if u.kind == kind})

    def cannot_tell(self, name="com.acme.base.LegacyCsvWriter"):
        return impact.impact(name, self.root).cannot_tell

    def add(self, path, text):
        """A new file in the shared copy, removed again after the test, with the folders made for it."""
        file = self.root / path
        new = [folder for folder in file.parents if not folder.exists()]
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text, encoding="utf-8")
        for folder in reversed(new):
            self.addCleanup(folder.rmdir)
        self.addCleanup(file.unlink)
        return file

    def company(self, change):
        company = self.root / "company.toml"
        self.addCleanup(company.write_text, company.read_text())
        company.write_text(change(company.read_text()))

    def later(self, name, repo="util-spring"):
        """Gives a file of the shared copy a time one minute ahead, until the test is over."""
        file = next((self.root / repo / "src").rglob(name))
        before = file.stat()
        self.addCleanup(os.utime, file, ns=(before.st_atime_ns, before.st_mtime_ns))
        os.utime(file, (time.time() + 60,) * 2)
        return file

    def test_answers_match_the_key(self):
        later = {"com.acme.orders.billing.PriceFormatter", "com.acme.trading.domain.Account"}   # bean names and mapping files come with plan 4
        for name, expected in self.key["uses"].items():
            if name in later:
                continue
            with self.subTest(name):
                answer = impact.impact(name, self.root)
                for kind, files in (("java", "java"), ("generated", "generated"), ("xml", "xml"), ("test", "related")):
                    self.assertEqual(self.files(answer, kind), expected[files], kind)
                self.assertEqual(answer.cannot_tell, BROKEN)

    def test_generated_code_has_a_path_that_can_be_opened(self):
        use = next(u for u in impact.impact("com.acme.api.soap.QuotePort", self.root).uses if u.kind == "generated")
        self.assertEqual(use.file, "trading-api-soap/target/generated-sources/wsimport/com/acme/api/soap/QuotesSoapService.java")
        self.assertTrue((self.root / use.repo / use.file).is_file())

    def test_the_line_is_the_use_and_not_the_import(self):
        use = next(u for u in impact.impact("com.acme.base.TextUtils", self.root).uses if u.file.endswith("TradeService.java"))
        source = (self.root / use.repo / use.file).read_text(encoding="utf-8").splitlines()
        self.assertIn("isBlank", source[use.line - 1])

    def test_a_test_that_loads_it_through_xml_says_so(self):
        use = next(u for u in impact.impact("com.acme.base.MaskingFormatter", self.root).uses if u.file.endswith("NotifyFlowXmlIT.java"))
        self.assertEqual(use.through, "notify-context.xml")

    def test_a_use_without_an_import_is_found(self):
        # NotifyContextTest asks for RateLimiter.class. It is in the same package, so there is no import
        use = next(u for u in impact.impact("com.acme.notify.RateLimiter", self.root).uses if u.file.endswith("NotifyContextTest.java"))
        self.assertEqual((use.kind, use.line, use.through), ("test", 16, None))

    def test_a_class_named_in_settings_is_found(self):
        self.add("util-spring/src/main/resources/plugin.yml", "a: 1\nformatter: com.acme.base.LegacyCsvWriter\n")
        uses = impact.impact("com.acme.base.LegacyCsvWriter", self.root).uses
        self.assertEqual([(u.kind, u.repo, u.file, u.line) for u in uses],
                         [("settings", "util-spring", "src/main/resources/plugin.yml", 2)])

    def test_two_classes_of_the_same_name_are_never_mixed_up(self):
        self.add("util-spring/src/main/java/com/acme/spring/Mixed.java",
                 "package com.acme.spring;\n\nimport com.acme.base.TextUtils;\n\n"
                 "class Mixed {\n    boolean blank(String s) {\n        return TextUtils.isBlank(s);\n    }\n}\n")
        self.assertIn("util-spring/Mixed.java", self.files(impact.impact("com.acme.base.TextUtils", self.root), "java"))
        self.assertNotIn("util-spring/Mixed.java", self.files(impact.impact("com.acme.spring.TextUtils", self.root), "java"))

    def test_unknown_is_never_nobody(self):
        for name in ("com.acme.base.NoSuchClass", "TextUtils", "base.TextUtils"):   # also without the whole package
            with self.subTest(name):
                self.assertEqual(self.cannot_tell(name), {**BROKEN, name: "no class of this name in these repositories"})

    def test_a_missing_repository_is_named(self):
        self.company(lambda text: text + '\n[[repo]]\nname = "billing-app"')
        self.assertEqual(self.cannot_tell(), {**BROKEN, "billing-app": "in company.toml, but there is no such folder"})

    def test_a_company_toml_without_repositories_says_nothing_about_uses(self):
        with tempfile.TemporaryDirectory() as empty:
            (Path(empty) / "company.toml").write_text("")
            code, output = self.run_impact("com.acme.base.TextUtils", empty)
            self.assertEqual(code, 3, output)
            self.assertIn('lists no repository. It needs [[repo]] and name = "<folder>" for each repository', output)
            self.assertNotIn("No use found", output)

    def test_changed_new_and_renamed_files_are_named(self):
        folder = "src/main/java/com/acme/spring/"
        stale = lambda what: {**BROKEN, "util-spring": STALE.format(what)}
        file = self.later("ContextHolder.java")
        self.assertEqual(self.cannot_tell(), stale(folder + "ContextHolder.java"))
        self.later("TextUtils.java")
        self.assertEqual(self.cannot_tell(), stale(folder + "ContextHolder.java and 1 more"))
        self.doCleanups()
        moved = file.with_name("Holder.java")
        file.rename(moved)   # a renamed file keeps its old time
        try:
            self.assertEqual(self.cannot_tell(), stale(folder + "Holder.java"))
        finally:
            moved.rename(file)
        self.add("util-spring/" + folder + "Plan.java", "package com.acme.spring;\n\nclass Plan {}\n")
        self.assertEqual(self.cannot_tell(), stale(folder + "Plan.java"))

    def test_what_is_left_of_a_deleted_class_is_listed(self):
        file = next((self.root / "util-notify/src").rglob("AuditClient.java"))
        content, before = file.read_bytes(), file.stat()
        file.unlink()
        try:
            answer = impact.impact("com.acme.notify.TradingNotificationService", self.root)
        finally:
            file.write_bytes(content)
            os.utime(file, ns=(before.st_atime_ns, before.st_mtime_ns))
        self.assertIn(("generated", "util-notify", "target/classes/com/acme/notify/AuditClient.class"),
                      [(u.kind, u.repo, u.file) for u in answer.uses])
        self.assertEqual(answer.cannot_tell, BROKEN)

    def test_a_folder_without_git_is_named(self):
        self.add("plain/Plan.java", "class Plan {}\n")
        self.company(lambda text: text + '\n[[repo]]\nname = "plain"')
        self.assertEqual(self.cannot_tell(), {**BROKEN, "plain": "not a Git repository, so its files can't be listed"})

    def test_a_repository_inside_another_is_named(self):
        inner = self.root / "util-spring" / "inner"
        self.addCleanup(samples._remove, inner)
        subprocess.run(["git", "init", "-q", str(inner)], check=True,
                       env={k: v for k, v in os.environ.items() if not k.startswith("GIT_")})
        (inner / "a.xml").write_text("<a/>")
        self.assertEqual(self.cannot_tell(), {**BROKEN, "util-spring": "inner/ is a repository or folder of its own, which isn't searched"})

    def test_a_project_that_company_toml_leaves_out_is_named(self):
        self.company(lambda text: text.replace('[[repo]]\nname = "orders-app"', ""))
        self.assertEqual(self.cannot_tell(), {**BROKEN, "orders-app": "has a pom.xml, but isn't in company.toml"})

    def run_impact(self, name, folder):
        done = subprocess.run([sys.executable, str(SCRIPT), name], cwd=folder,
                              capture_output=True, text=True, encoding="utf-8")
        return done.returncode, done.stdout + done.stderr

    def test_without_company_toml_the_answer_says_what_it_needs(self):
        with tempfile.TemporaryDirectory() as empty:
            code, output = self.run_impact("com.acme.base.TextUtils", empty)
        self.assertEqual(code, 3, output)
        self.assertIn('there is none here or above. It needs [[repo]] and name = "<folder>" for each repository', output)

    def test_the_script_prints_the_answer_from_any_folder_below(self):
        code, output = self.run_impact("com.acme.base.MaskingFormatter", self.root / "util-base" / "src")
        self.assertEqual(code, 3, output)   # broken-lib
        self.assertIn("com.acme.base.MaskingFormatter\nFiles that use it: 4. Entries under \"Can't tell\": 1.\n\nUsed by\n"
                      "  xml       util-notify   src/main/resources/notify-context.xml:", output)
        self.assertIn("  test      trading-app   src/test/java/com/acme/trading/NotifyFlowXmlIT.java, through notify-context.xml\n", output)
        self.assertTrue(output.endswith(END), output)
        self.assertNotIn("isn't searched", output)   # asked inside a listed repository

    def test_it_writes_nothing_connects_nowhere_and_starts_only_git(self):   # the README promises this for a security review
        done = subprocess.run([sys.executable, "-B", "-c", WATCH, str(SCRIPT), "com.acme.base.TextUtils"], cwd=self.root,
                              capture_output=True, text=True, encoding="utf-8")
        self.assertIn("Used by", done.stdout)
        self.assertEqual(set(done.stderr.splitlines()), {"started git rev-parse", "started git ls-files"})

    def test_git_starts_no_program_that_a_repository_names(self):
        started = self.root / "started.txt"
        git(self.root / "util-base", "config", "core.fsmonitor", f"touch '{started.as_posix()}' #")
        self.addCleanup(git, self.root / "util-base", "config", "--unset", "core.fsmonitor")
        self.assertIn("Used by", self.run_impact("com.acme.base.TextUtils", self.root)[1])
        self.assertFalse(started.exists())

    @unittest.skipUnless(os.name == "nt", "only Windows also looks in the current folder")
    def test_a_git_in_the_current_folder_is_not_started(self):
        foreign = Path(shutil.copy(shutil.which("where"), self.root / "git.exe"))   # any other program
        self.addCleanup(foreign.unlink)
        with mock.patch.dict(os.environ):
            os.environ.pop("NoDefaultCurrentDirectoryInExePath", None)   # some agents set it for their commands
            self.assertNotIn("Git", self.run_impact("com.acme.base.TextUtils", self.root)[1])   # no "Git failed", no "not a Git repository"

    def test_git_downloads_nothing_in_a_partial_clone(self):
        found = subprocess.run(["git", "--version"], capture_output=True, text=True, check=True).stdout
        if tuple(map(int, re.findall(r"\d+", found)[:2])) < (2, 45):
            self.skipTest(f"needs Git 2.45 or newer, and has {found.split()[2]}")
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
            origin, clone = Path(temp, "origin"), Path(temp, "clone")
            for file in ("a/A.java", "b/.gitignore"):
                (origin / file).parent.mkdir(parents=True)
                (origin / file).write_text(file)
            git(origin, "init", "-q")
            git(origin, "config", "uploadpack.allowFilter", "true")
            git(origin, "add", ".")
            git(origin, "-c", "user.name=x", "-c", "user.email=x@example.invalid", "commit", "-qm", "x")
            git(origin, "clone", "-q", "--filter=blob:none", "--sparse", origin.as_uri(), str(clone))
            git(clone, "sparse-checkout", "set", "a")
            (clone / "b").mkdir()   # left from a build, so Git wants to know what is ignored there
            (clone / "b/left.txt").write_text("x")
            missing = lambda: impact.git(clone, "rev-list", "--objects", "--all", "--missing=print").stdout.count("?")
            self.assertEqual(missing(), 1)   # b/.gitignore
            self.assertIn("b/left.txt", impact.git(clone, "ls-files", "-co", "--exclude-standard").stdout)
            self.assertEqual(missing(), 1)

    def test_a_plain_folder_is_no_checkout(self):
        folder = self.add("plain-notes/a.txt", "").parent
        self.assertNotIn("plain-notes", self.run_impact("com.acme.base.TextUtils", folder)[1])

    def test_the_script_fails_if_it_cant_tell(self):
        code, output = self.run_impact("com.acme.base.NoSuchClass", self.root)
        self.assertEqual(code, 3, output)
        self.assertIn("\nNo use found.\n", output)
        self.assertTrue(output.endswith(END), output)
        self.assertIn("  com.acme.base.NoSuchClass no class of this name in these repositories\n", output)
        self.assertEqual(output.splitlines()[1], "Files that use it: 0. Entries under \"Can't tell\": 2.")
        with tempfile.TemporaryDirectory() as empty:
            code, output = self.run_impact("com.acme.base.TextUtils", empty)
            self.assertEqual(code, 3, output)
            self.assertEqual(output.splitlines()[1], "Entries under \"Can't tell\": 1.")   # nothing was searched

    def test_the_second_line_counts_the_files_that_use_the_class(self):
        lines = self.run_impact("com.acme.base.TextUtils", self.root)[1].splitlines()
        used = lines[lines.index("Used by") + 1:lines.index("Can't tell")]
        self.assertEqual(lines[1], f"Files that use it: {len(used)}. Entries under \"Can't tell\": 1.")

    def test_tests_are_also_what_is_compiled_or_generated_for_tests(self):
        for file in ("app/src/test/kotlin/A.kt", "app/target/test-classes/A.class",
                     "app/target/generated-test-sources/annotations/A.java", "app/target/generated-test-resources/a.xml"):
            self.assertTrue(impact.is_test(file), file)
        for file in ("app/src/main/java/A.java", "app/target/classes/A.class", "app/target/generated-sources/A.java"):
            self.assertFalse(impact.is_test(file), file)

    def test_a_folder_that_may_not_be_read_does_not_stop_the_answer(self):
        # up to Python 3.13, these methods of Path raise in a folder such as lost+found
        with mock.patch.object(Path, "exists", side_effect=PermissionError), \
                mock.patch.object(Path, "is_file", side_effect=PermissionError):
            self.assertIsNone(impact.unlisted(self.root / "lost+found", self.root, []))

class SmallRepositoriesTest(unittest.TestCase):
    """Two tiny repositories, compiled once, and one with faults that never is. Each case has a class of its own."""
    FILES = {
        # com.acme.lib, the classes that are asked for
        **{f"lib/src/main/java/com/acme/lib/{n}.java": f"package com.acme.lib;\n\npublic class {n} {{}}\n"
           for n in ("Typed", "Defined", "Helped", "Contexted", "Logged", "Wild", "Umlauted", "Set", "Wide", "Lonely")},
        "lib/src/main/java/com/acme/lib/package-info.java": "@Uses(com.acme.lib.Typed.class)\npackage com.acme.lib;\n",
        "lib/src/main/java/com/acme/lib/Licensed.java": "/* licence */ package com.acme.lib;\n\npublic class Licensed {}\n",
        "lib/src/main/java/com/acme/lib/Reader.java": "/* licence */ package com.acme.lib;\n\nclass Reader {\n    Object o = Licensed.class;\n}\n",
        "lib/src/main/java/com/acme/lib/Uses.java": "package com.acme.lib;\n\n@interface Uses {\n    Class<?> value();\n}\n",
        "lib/pom.xml": "<project/>\n",
        # users that don't name the class they use
        **{f"lib/src/main/java/com/acme/lib/{n.partition('<')[0]}.java": f"package com.acme.lib;\n\npublic class {n} {{ {body} }}\n" for n, body in (
            ("Quiet", "public void run() {}"), ("Nest", "public static class Egg { public void run() {} }"),
            ("Limits", "public static final int MAX = 5;"), ("Holder", "public Quiet quiet; public Nest.Egg egg;"),
            ("Box<T>", ""), ("Maker", "public static Quiet make() { return null; } public void take(int i, Quiet q) {} "
                              "public static java.util.List<Box<String>> boxes() { return null; }"))},
        "app/pom.xml": "<project/>\n",
        **{f"app/src/main/java/com/acme/app/{n}.java": f"package com.acme.app;\n\nimport com.acme.lib.*;\n\nclass {n} {{ {body} }}\n" for n, body in (
            ("Caller", "void go() { Maker.make().run(); }"), ("FieldReader", "Object o = new Holder().quiet;"),
            ("Giver", "void go() { new Maker().take(1, null); }"), ("EggReader", "Object o = new Holder().egg;"),
            ("Boxes", "void go() { var boxes = Maker.boxes(); }"))},
        "app/src/main/java/com/acme/app/Bounded.java": "package com.acme.app;\n\nimport com.acme.lib.Limits;\n\nclass Bounded {\n    int max = Limits.MAX;\n}\n",
        "app/src/main/java/com/acme/app/Pair.java": "package com.acme.app;\n\nclass Pair {}\n\nclass Hidden {\n    void go() { com.acme.lib.Maker.make().run(); }\n}\n",
        "app/src/main/java/com/acme/app/Twin.java": "package com.acme.app;\n\nclass Twin {}\n",
        "app/tools/pom.xml": "<project/>\n",
        "app/tools/src/main/java/com/acme/app/Twin.java": "package com.acme.app;\n\nclass Twin {\n    void go() { com.acme.lib.Maker.make().run(); }\n}\n",
        "app/src/test/java/com/acme/app/HiddenTest.java": "package com.acme.app;\n\nclass HiddenTest {\n    Object o = new Hidden();\n}\n",
        "app/src/test/java/com/acme/app/Xml.java": "package com.acme.app;\n\n@interface Xml {\n    String value();\n}\n",
        "app/src/main/java/com/acme/app/package-info.java": "package com.acme.app;\n",
        "app/src/test/resources/Sample.java": "class Sample {}\n",
        "lib/src/main/resources/log.properties": "log4j.logger.com.acme.lib.Logged=DEBUG\n",
        "lib/src/main/resources/app.properties": "formatter=com.acme.lib.Set\n",
        # second step: through a test XML file, a base test, and a base test that loads XML
        "app/src/main/java/com/acme/app/Service.java": "package com.acme.app;\n\nimport com.acme.lib.Defined;\n\npublic class Service {\n    Defined d;\n}\n",
        "app/src/test/resources/flow-context.xml": '<beans><bean class="com.acme.app.Service"/></beans>\n',
        "app/src/test/java/com/acme/app/FlowIT.java": 'package com.acme.app;\n\n@Xml("flow-context.xml")\nclass FlowIT {}\n',
        "app/src/test/java/com/acme/app/AbstractHelpTest.java": "package com.acme.app;\n\nimport com.acme.lib.Helped;\n\nabstract class AbstractHelpTest {\n    Helped h;\n}\n",
        "app/src/test/java/com/acme/app/HelpTest.java": "package com.acme.app;\n\nclass HelpTest extends AbstractHelpTest {}\n",
        "app/src/main/resources/base-context.xml": '<beans><bean class="com.acme.lib.Contexted"/></beans>\n',
        "app/src/test/java/com/acme/app/AbstractContextTest.java": 'package com.acme.app;\n\n@Xml("base-context.xml")\nabstract class AbstractContextTest {}\n',
        "app/src/test/java/com/acme/app/ConcreteTest.java": "package com.acme.app;\n\nclass ConcreteTest extends AbstractContextTest {}\n",
        "app/src/main/java/com/acme/app/Wildcard.java": "package com.acme.app;\n\nimport com.acme.lib.*;\n\nclass Wildcard {\n    // see Wild\n}\n",
        "app/src/main/java/com/acme/app/Pr\u00fcfung.java": "package com.acme.app;\n\n// com.acme.lib.Umlauted\nclass Pruefung {}\n",
        # a tracked file that .gitignore covers
        "app/.gitignore": "generated/\n",
        "app/src/main/java/com/acme/app/generated/Gen.java": "package com.acme.app.generated;\n\nclass Gen {}\n",
        # files that no build compiles as their folder suggests, or at all
        "app/.mvn/wrapper/Downloader.java": "class Downloader {}\n",
        "app/src/main/java/com/acme/app/Old.java": "package com.acme.app;\n\nimport java.util.List;\n\n// gone\n/* class Old {} */\n",
        "app/src/main/java/Tool.java": "package com.acme.tool;\n\nclass Tool {}\n",
        # a file that isn't compiled, and one that isn't on disk
        "odd/Read.java": "class Read {}\n",
        "odd/away.xml": "<a/>\n",
    }

    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        cls.addClassCleanup(folder.cleanup)
        cls.root = Path(folder.name)
        for name, text in cls.FILES.items():
            (cls.root / name).parent.mkdir(parents=True, exist_ok=True)
            (cls.root / name).write_text(text, encoding="utf-8")
        (cls.root / "lib/src/main/resources/wide.xml").write_text('<bean class="com.acme.lib.Wide"/>', encoding="utf-16")
        for repo in ("lib", "app", "odd"):
            git(cls.root / repo, "init", "-q")
            git(cls.root / repo, "add", "-A")
        git(cls.root / "app", "add", "-f", "src/main/java/com/acme/app/generated/Gen.java")
        git(cls.root / "odd", "update-index", "--skip-worktree", "away.xml")   # as in a sparse checkout
        (cls.root / "odd/away.xml").unlink()
        # the folder of the repositories is a Git repository too, which ignores them, with other things beside them
        git(cls.root, "init", "-q")
        (cls.root / ".gitignore").write_text("lib/\napp/\nodd/\n")
        (cls.root / ".claude").mkdir()
        (cls.root / ".claude/settings.local.json").write_text("{}")
        (cls.root / "notes").mkdir()
        (cls.root / "notes/tool.py").write_text("print(1)\n")
        (cls.root / "company.toml").write_text('[[repo]]\nname = "lib"\n[[repo]]\nname = "app"\n[[repo]]\nname = "odd"\n')
        lib = cls.root / "lib/target/classes"
        for module in ("lib", "app", "app/tools"):
            folder = cls.root / module
            javac(folder / "target/classes", (folder / "src/main/java").rglob("*.java"), lib)
            if (folder / "src/test/java").is_dir():
                javac(folder / "target/test-classes", (folder / "src/test/java").rglob("*.java"), folder / "target/classes", lib)

    def answer(self, name):
        return impact.impact(f"com.acme.lib.{name}", self.root)

    def users(self, name):
        return {Path(u.file).name for u in self.answer(name).uses}

    def test_package_info_is_searched(self):
        self.assertIn("package-info.java", self.users("Typed"))

    def test_a_test_that_loads_a_test_xml_which_names_a_user_is_listed(self):
        self.assertIn("FlowIT.java", self.users("Defined"))

    def test_a_test_that_extends_a_test_that_uses_it_is_listed(self):
        self.assertLessEqual({"AbstractHelpTest.java", "HelpTest.java"}, self.users("Helped"))

    def test_a_test_that_extends_a_test_that_loads_it_is_listed(self):
        self.assertIn("ConcreteTest.java", self.users("Contexted"))

    def test_a_full_name_after_a_dot_is_found(self):
        self.assertIn("log.properties", self.users("Logged"))

    def test_a_comment_before_the_package_hides_nothing(self):
        self.assertIn("Reader.java", self.users("Licensed"))

    def test_a_wildcard_import_counts(self):
        self.assertIn("Wildcard.java", self.users("Wild"))

    def test_a_file_name_with_an_umlaut_is_searched(self):
        self.assertIn("Pr\u00fcfung.java", self.users("Umlauted"))

    def test_a_properties_file_is_searched(self):
        self.assertEqual([u.kind for u in self.answer("Set").uses], ["settings"])

    def test_a_utf_16_file_is_read(self):
        self.assertIn("wide.xml", self.users("Wide"))

    def test_folders_beside_the_repositories_and_ignored_tracked_files_are_no_reason(self):
        self.assertEqual(list(self.answer("Lonely").cannot_tell), ["odd"])

    def test_users_that_never_name_the_class_are_found(self):
        uses = {u.file: u for u in self.answer("Quiet").uses if u.repo == "app"}
        java = "src/main/java/com/acme/app/"
        self.assertEqual({f for f, u in uses.items() if u.kind == "java"},
                         {java + "Caller.java", java + "FieldReader.java", java + "Giver.java", java + "Pair.java", "tools/" + java + "Twin.java"})
        self.assertEqual((uses[java + "Caller.java"].line, uses[java + "Caller.java"].through), (None, "compiled code"))
        self.assertEqual([Path(f).name for f, u in uses.items() if u.kind == "test"], ["HiddenTest.java"])

    def test_a_user_of_a_nested_class_uses_the_outer_one(self):
        self.assertIn("EggReader.java", self.users("Nest"))

    def test_a_constant_that_the_compiler_copies_is_found(self):
        use = next(u for u in self.answer("Limits").uses if u.file.endswith("Bounded.java"))
        self.assertEqual((use.line, use.through), (6, None))

    def test_code_that_needs_no_compiled_class_is_no_reason(self):
        self.assertEqual(list(self.answer("Quiet").cannot_tell), ["odd"])

    def test_a_repository_that_was_never_compiled_is_named(self):
        self.assertEqual(self.answer("Lonely").cannot_tell["odd"],
                         "1 files that Git lists aren't on disk; " + STALE.format("Read.java"))

    def damage(self, name, content):
        """Changes a class file of lib, until the test is over. It keeps its time."""
        file = self.root / f"lib/target/classes/com/acme/lib/{name}.class"
        before, old = file.stat(), file.read_bytes()
        self.addCleanup(os.utime, file, ns=(before.st_atime_ns, before.st_mtime_ns))
        self.addCleanup(file.write_bytes, old)
        file.write_bytes(content(old))
        os.utime(file, ns=(before.st_atime_ns, before.st_mtime_ns))

    def project(self, name, files, listed=True):
        """A further repository beside the others, until the test is over."""
        folder = self.root / name
        self.addCleanup(samples._remove, folder)
        for file, text in files.items():
            (folder / file).parent.mkdir(parents=True, exist_ok=True)
            (folder / file).write_text(text, encoding="utf-8")
        (folder / ".gitignore").write_text("target/\n")
        git(folder, "init", "-q")
        git(folder, "add", "-A")
        if listed:
            company = self.root / "company.toml"
            self.addCleanup(company.write_text, company.read_text())
            company.write_text(company.read_text() + f'[[repo]]\nname = "{name}"\n')
        return folder

    def test_a_damaged_class_file_is_named(self):
        self.damage("Lonely", lambda old: old[:100])
        self.assertEqual(self.answer("Lonely").cannot_tell["lib"], DAMAGED.format("target/classes/com/acme/lib/Lonely.class"))

    def test_a_class_that_eclipse_compiled_with_errors_is_named_instead_of_stale_files(self):
        self.damage("Lonely", lambda old: b"")
        self.damage("Wide", lambda old: old + b"java/lang/Error: \n\t")   # its message, in any language
        self.assertEqual(self.answer("Lonely").cannot_tell["lib"],
                         DAMAGED.format("target/classes/com/acme/lib/Lonely.class and 1 more"))

    def test_the_line_break_of_an_eclipse_message_alone_is_no_damage(self):
        self.damage("Wide", lambda old: old + b": \n\t")
        self.assertNotIn("lib", self.answer("Lonely").cannot_tell)

    def test_a_nested_class_named_only_in_a_descriptor_counts_for_the_outer_ones(self):
        data = class_file("User", "(La/Nest$Egg$Yolk;)V")   # as Eclipse writes it
        self.assertLessEqual({"a.Nest", "a.Nest$Egg", "a.Nest$Egg$Yolk"}, impact.read_class(data)[1])

    def test_a_class_named_only_in_front_of_type_arguments_is_found(self):
        self.assertIn("Boxes.java", self.users("Box"))

    def test_a_contract_in_a_module_without_classes_is_named(self):
        for name, file, text in (("proto", "src/main/proto/order.proto", ""),
                                 ("yml", "openapi.yaml", "openapi: 3.0.1\n"),
                                 ("json", "openapi.json", '{\n  "swagger": "2.0"\n}\n'),
                                 ("kt", "src/main/kotlin/A.kt", "")):
            with self.subTest(name):
                folder = self.project(name, {"pom.xml": "<project/>", file: text})
                (folder / "target/classes").mkdir(parents=True)   # as an editor or a failed build leaves it
                self.assertEqual(self.answer("Lonely").cannot_tell[name], STALE.format(file))

    def test_a_contract_is_named_unless_it_is_only_shipped(self):
        pom = ('<project xmlns="http://maven.apache.org/POM/4.0.0"><build><plugins><plugin><artifactId>maven-jar-plugin</artifactId></plugin>'
               "<plugin><groupId>org.apache.maven.plugins</groupId><artifactId>maven-source-plugin</artifactId></plugin></plugins></build>"
               "<profiles><profile><build><plugins>{}</plugins></build></profile></profiles></project>")
        cxf = pom.format("<plugin><groupId>org.apache.cxf</groupId><artifactId>cxf-codegen-plugin</artifactId></plugin>")
        ant = pom.format("<plugin><artifactId>maven-antrun-plugin</artifactId></plugin>")
        copies = {"target/classes/schemas/orders.xsd": "", "target/test-classes/orders.wsdl": ""}
        every = "src/main/webapp/web.wsdl and 2 more"
        for name, text, target, named in (("copied", pom.format(""), copies, None), ("copied-generator", cxf, copies, every),
                                          ("copied-ant", ant, copies, every), ("copied-broken-pom", "<project><build>", copies, every),
                                          ("not-copied", pom.format(""), {"target/classes/a.txt": ""}, "src/main/xsd/orders.xsd and 1 more"),
                                          ("packaged-generator", cxf, {"target/maven-archiver/pom.properties": ""}, None)):
            with self.subTest(name):
                self.project(name, {"pom.xml": text, "src/main/webapp/web.wsdl": "", "src/main/xsd/orders.xsd": "",
                                    "src/test/resources/orders.wsdl": "", **target})
                self.assertEqual(self.answer("Lonely").cannot_tell.get(name), named and STALE.format(named))

    def test_a_kotlin_file_without_its_class_is_named_even_if_it_was_packaged_or_copied(self):
        # an editor copies it to target/classes, and removes its class there
        self.project("kotlin", {"pom.xml": "<project/>", "src/main/kotlin/A.kt": "", "src/main/resources/logback.groovy": "",
                                "target/classes/A.kt": "", "target/maven-archiver/pom.properties": ""})
        self.assertEqual(self.answer("Lonely").cannot_tell["kotlin"], STALE.format("src/main/kotlin/A.kt"))

    def test_modules_without_code_or_contracts_are_not_named(self):
        folder = self.project("shapes", {
            "pom.xml": "<project><packaging>pom</packaging></project>", "all.xsd": "",
            "ear/pom.xml": '<project xmlns="http://maven.apache.org/POM/4.0.0"><packaging>ear</packaging></project>',
            "ear/all.xsd": "",
            "docker/pom.xml": "<project/>", "docker/src/main/docker/Dockerfile": "",
            "web/pom.xml": "<project/>", "web/src/main/webapp/schemas/all.xsd": "",
            "settings/pom.xml": "<project/>", "settings/ci.yml": "swagger-ui: 3\nurl: /openapi: 3\n",
            "gone/pom.xml": "<project/>", "gone/a.proto": ""})
        for file in ("gone/pom.xml", "gone/a.proto"):   # deleted, but not yet in Git
            (folder / file).unlink()
        self.assertNotIn("shapes", self.answer("Lonely").cannot_tell)

    def test_a_contract_that_cant_be_read_counts_unless_it_isnt_there(self):
        self.assertFalse(impact.makes_classes(self.root / "lib/x.json"))
        (self.root / "notes/folder.json").mkdir()   # reading a folder fails
        self.addCleanup((self.root / "notes/folder.json").rmdir)
        self.assertTrue(impact.makes_classes(self.root / "notes/folder.json"))

    def test_a_generated_file_without_its_class_is_named(self):
        own = "package com.acme.gen;\n\nclass Own {}\n"
        folder = self.project("gen", {"pom.xml": "<project/>", "src/main/java/com/acme/gen/Own.java": own,
                                      "src/main/groovy/com/acme/gen/Stub.groovy": ""})
        classes = folder / "target/classes"
        javac(classes, [folder / "src/main/java/com/acme/gen/Own.java"])
        (classes / "com/acme/gen/Stub.class").write_bytes(class_file("com/acme/gen/Stub", source="Stub.groovy"))
        time.sleep(0.05)
        for file in ("groovy-stubs/main/com/acme/gen/Stub.java", "delombok/com/acme/gen/Own.java",
                     "x/com/acme/gen/package-info.java", "x/src/test/java/com/acme/gen/ApiTest.java",
                     "x/src/main/resources/Template.java", "x/com/acme/gen/Missing.java"):
            made = folder / "target/generated-sources" / file
            made.parent.mkdir(parents=True, exist_ok=True)
            made.write_text(own)
        others = folder / "target/generated-sources/x/com/acme/gen/Others.java"   # none of its classes has its name
        others.write_text("package com.acme.gen;\n\nclass First {}\n")
        javac(classes, [others])
        self.assertEqual(self.answer("Lonely").cannot_tell["gen"],
                         STALE.format("target/generated-sources/x/com/acme/gen/Missing.java"))

    def test_a_generated_file_outside_the_folder_of_its_package_is_named_only_without_its_class(self):
        folder = self.project("flat", {"pom.xml": "<project/>"})
        made = folder / "target/generated-sources/antlr4/ExprParser.java"
        made.parent.mkdir(parents=True)
        made.write_text("// Generated\npackage com.acme.flat;\n\nclass ExprParser {}\n")
        javac(folder / "target/classes", [made])
        self.assertNotIn("flat", self.answer("Lonely").cannot_tell)
        made.write_text("package com.acme.other;\n\nclass ExprParser {}\n")   # the class of the same name isn't its own
        self.assertEqual(self.answer("Lonely").cannot_tell["flat"], STALE.format("target/generated-sources/antlr4/ExprParser.java"))

    def test_a_generated_file_that_cant_be_read_is_named(self):
        folder = self.project("unread", {"pom.xml": "<project/>"})
        (folder / "target/generated-sources/Odd.java").mkdir(parents=True)   # reading a folder fails
        self.assertEqual(self.answer("Lonely").cannot_tell["unread"], STALE.format("target/generated-sources/Odd.java"))

    def test_a_package_behind_an_annotation_on_the_same_line_is_no_reason(self):
        file = "src/main/java/com/acme/old/package-info.java"
        folder = self.project("old", {"pom.xml": "<project/>", file: "@Deprecated package com.acme.old;\n"})
        javac(folder / "target/classes", [folder / file])
        self.assertNotIn("old", self.answer("Lonely").cannot_tell)

    def test_a_pom_in_another_encoding_is_read(self):
        for encoding in ("GBK", "UTF-16"):
            with self.subTest(encoding):
                folder = self.project(encoding, {"pom.xml": "", "all.xsd": ""})
                (folder / "pom.xml").write_bytes(f'<?xml version="1.0" encoding="{encoding}"?>'
                                                 "<project><!-- \u4e2d --><packaging>pom</packaging></project>".encode(encoding))
                self.assertNotIn(encoding, self.answer("Lonely").cannot_tell)

    def test_a_generated_class_does_not_stand_for_a_file_of_another_module(self):
        folder = self.project("two", {
            "a/pom.xml": "<project/>", "b/pom.xml": "<project/>",
            "b/src/main/java/com/acme/two/Quote.java": "package com.acme.two;\n\nclass Quote {}\n"})
        made = folder / "a/target/generated-sources/x/com/acme/two/Quote.java"
        made.parent.mkdir(parents=True)
        made.write_text("package com.acme.two;\n\nclass Quote {}\n")
        javac(folder / "a/target/classes", [made])
        self.assertEqual(self.answer("Lonely").cannot_tell["two"], STALE.format("b/src/main/java/com/acme/two/Quote.java"))

    def test_a_class_belongs_to_the_file_of_its_own_side_and_folder(self):
        source = "package com.acme.same;\n\nclass Same {}\n"
        folder = self.project("same", {
            "pom.xml": "<project/>", "docs/Same.java": source, "src/main/java/com/acme/same/Same.java": source,
            "src/test/java/com/acme/same/Same.java": source})
        for side, classes in (("main", "classes"), ("test", "test-classes")):
            javac(folder / "target" / classes, [folder / f"src/{side}/java/com/acme/same/Same.java"])
        self.assertEqual(self.answer("Lonely").cannot_tell["same"], STALE.format("docs/Same.java"))

    def test_an_unlisted_repository_with_its_pom_one_folder_deeper_is_named(self):
        self.project("billing", {"backend/pom.xml": "<project/>"}, listed=False)
        plain = self.root / "plain"
        self.addCleanup(samples._remove, plain)
        (plain / "backend").mkdir(parents=True)
        (plain / "backend/pom.xml").write_text("<project/>")   # no .git: it couldn't be listed either
        cannot_tell = self.answer("Lonely").cannot_tell
        self.assertEqual(cannot_tell["billing"], "has a pom.xml, but isn't in company.toml")
        self.assertNotIn("plain", cannot_tell)

    def test_an_unlisted_repository_with_its_pom_further_down_is_named(self):
        self.project("deep", {"services/backend/pom.xml": "<project/>"}, listed=False)
        self.project("docs-only", {"a.md": ""}, listed=False)
        broken = self.root / "broken"
        self.addCleanup(samples._remove, broken)
        broken.mkdir()
        (broken / ".git").write_text("gitdir: nowhere\n")
        cannot_tell = self.answer("Lonely").cannot_tell
        self.assertEqual(cannot_tell["deep"], "has a pom.xml, but isn't in company.toml")
        self.assertNotIn("docs-only", cannot_tell)
        self.assertTrue(cannot_tell["broken"].startswith("isn't in company.toml, and Git failed: "), cannot_tell["broken"])

    def test_a_worktree_of_a_listed_repository_beside_it_is_not_named(self):
        repo = self.project("main", {"pom.xml": "<project/>"})
        git(repo, "-c", "user.name=x", "-c", "user.email=x@example.invalid", "-c", "commit.gpgsign=false", "commit", "-qm", "x")
        tree = self.root / "main-task"
        self.addCleanup(samples._remove, tree)
        git(repo, "worktree", "add", "-q", str(tree), "-b", "task")
        self.assertNotIn("main-task", self.answer("Lonely").cannot_tell)
        (tree / ".git").unlink()   # Git hides it, and Windows doesn't write into a hidden file
        (tree / ".git").write_text("gitdir: ../main/.git/worktrees/main-task\n")
        self.assertNotIn("main-task", self.answer("Lonely").cannot_tell)

    def test_a_checkout_outside_the_root_is_named_by_its_full_path(self):
        temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)   # as behind a link in the root
        self.addCleanup(temp.cleanup)
        outside = Path(temp.name).resolve()
        git(outside, "init", "-q")
        with mock.patch.object(Path, "cwd", return_value=outside):
            self.assertEqual(impact.unsearched_checkout(self.root, ["lib"]),
                             {outside.as_posix(): "you are in this checkout, but it isn't searched"})

    def test_the_script_names_a_checkout_that_it_is_asked_in_but_does_not_search(self):
        tree = self.root / "app/.claude/worktrees/task-1"
        self.addCleanup(samples._remove, self.root / "app/.claude")
        (tree / "src").mkdir(parents=True)
        git(tree, "init", "-q")
        done = subprocess.run([sys.executable, str(SCRIPT), "com.acme.lib.Quiet"], cwd=tree / "src",
                              capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(done.returncode, 3, done.stdout + done.stderr)
        self.assertIn("  app/.claude/worktrees/task-1 you are in this checkout, but it isn't searched\n", done.stdout)

    def test_the_script_succeeds_if_everything_is_compiled(self):
        company = self.root / "company.toml"
        self.addCleanup(company.write_text, company.read_text())
        company.write_text('[[repo]]\nname = "lib"\n[[repo]]\nname = "app"\n')
        done = subprocess.run([sys.executable, str(SCRIPT), "com.acme.lib.Quiet"], cwd=self.root,
                              capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("  java      app           src/main/java/com/acme/app/Caller.java, through compiled code\n", done.stdout)

    def test_a_listed_folder_without_its_own_git_is_named_inside_a_git_folder(self):
        company = self.root / "company.toml"
        self.addCleanup(company.write_text, company.read_text())
        company.write_text(company.read_text() + '[[repo]]\nname = "notes"\n')
        self.assertEqual(self.answer("Lonely").cannot_tell["notes"], "not a Git repository, so its files can't be listed")

    def test_the_git_variables_of_a_hook_are_ignored(self):
        with mock.patch.dict(os.environ, GIT_DIR=str(self.root / "no-such-folder")):
            self.assertEqual(self.users("Set"), {"app.properties"})   # or nothing of lib would be listed

if __name__ == "__main__":
    unittest.main()
