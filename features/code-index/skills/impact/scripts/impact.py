"""Who uses a class, across the repositories that company.toml lists?
Usage: python impact.py CLASS, with the full name of the class, such as com.acme.base.TextUtils
"""
import os, re, struct, subprocess, sys, tomllib
import xml.etree.ElementTree as ElementTree
from dataclasses import dataclass, field
from pathlib import Path

KINDS = ("java", "generated", "xml", "settings", "test")
SEARCHED = {".java": "java", ".xml": "xml", ".properties": "settings", ".yml": "settings", ".yaml": "settings"}
STALE = ('not compiled since the last change: {}. Run "mvn test-compile" there and ask again. '
         'What stays after a build without errors is left out by it')
DAMAGED = 'damaged, or compiled with errors: {}. Run "mvn clean test-compile" there and ask again'
LIMITS = ("Not looked for: files other than Java, XML, properties and YAML, beans used only by their name, "
          "short class names in Hibernate mapping files, classes found only by a component scan, names built at run time.\n"
          "If a listed class extends or implements this one, ask for it too: calls through it aren't listed. "
          "Only the repositories in company.toml are searched, each as it was last compiled, with the library versions of that time.")
# the size of each kind of entry in the constant pool of a class file, without the texts
SIZE = {3: 5, 4: 5, 5: 9, 6: 9, 7: 3, 8: 3, 9: 5, 10: 5, 11: 5, 12: 5, 15: 4, 16: 3, 17: 5, 18: 5, 19: 3, 20: 3}
# in a descriptor or signature, a class stands between L and ; or <. A primitive type can be before the L, as in (ILa/B;)V
TYPE = re.compile(r"L([^;<>:()\[/.]+(?:/[^;<>:()\[/.]+)*)(?=[;<])")

@dataclass(frozen=True)
class Use:
    kind: str
    repo: str
    file: str
    line: int | None
    through: str | None

@dataclass
class Answer:
    uses: list[Use] = field(default_factory=list)
    cannot_tell: dict[str, str] = field(default_factory=dict)
    searched: bool = False   # or there is nothing to say about uses
    repos: list[str] = field(default_factory=list)

def read(path: Path) -> str:
    data = path.read_bytes()
    return data.decode("utf-16" if data[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig", errors="replace")

COMMENT = r"/\*[^*]*\*+(?:[^/*][^*]*\*+)*/"   # written so that a long comment can't make the pattern backtrack

def package(source: str) -> str:
    # the first pattern allows comments in front of it on the same line, the second annotations, as in package-info.java
    found = (re.match(rf"(?:\s|//[^\n]*\n|{COMMENT})*package\s+([\w.]+)\s*;", source)
             or re.search(r"^\s*package\s+([\w.]+)\s*;", source, re.M))
    return found[1] if found else ""

def find_root() -> Path | None:
    return next((folder for folder in (Path.cwd(), *Path.cwd().parents) if (folder / "company.toml").is_file()), None)

def environment() -> dict:
    # inside a Git hook, the GIT_* variables would point at the wrong repository. In a partial clone, Git would download files
    return {k: v for k, v in os.environ.items() if not k.upper().startswith("GIT_")} | {"GIT_NO_LAZY_FETCH": "1"}

def unsearched_checkout(root: Path, repos: list[str]) -> dict[str, str]:
    """The Git checkout of the current folder, if the root doesn't lie in it and it isn't one of the repositories."""
    here, root = Path.cwd(), root.resolve()
    top = git(here, "rev-parse", "--show-toplevel")
    if top.returncode:
        return {} if "not a git repository" in top.stderr else {str(here): f"Git failed: {top.stderr.strip()}"}
    top = Path(top.stdout.rstrip("\n")).resolve()
    if root.is_relative_to(top) or any(top == (root / repo).resolve() for repo in repos):
        return {}
    name = top.relative_to(root) if top.is_relative_to(root) else top   # a repository can be a link to another place
    return {name.as_posix(): "you are in this checkout, but it isn't searched"}

def unlisted(folder: Path, root: Path, repos: list[str]) -> str | None:
    """Why a folder beside the repositories may hold users, if it isn't in company.toml."""
    if not os.path.exists(folder / ".git"):   # up to Python 3.13, Path.exists fails in a folder that may not be read
        return "has a pom.xml, but isn't in company.toml" if os.path.isfile(folder / "pom.xml") else None
    if os.path.isfile(folder / ".git"):   # a worktree of a listed repository is only another branch of it
        link = (folder / read(folder / ".git").removeprefix("gitdir:").strip()).resolve()
        if any(link.is_relative_to((root / repo / ".git").resolve()) for repo in repos):
            return None
    poms = git(folder, "ls-files", "-co", "--exclude-standard", "-z", "--", ":(glob)**/pom.xml")
    if poms.returncode:
        return f"isn't in company.toml, and Git failed: {poms.stderr.strip()}"
    return "has a pom.xml, but isn't in company.toml" if poms.stdout else None

def git(folder: Path, *args: str) -> subprocess.CompletedProcess:
    # without this option, Git may start a program that the settings name
    return subprocess.run(["git", "-C", str(folder), "-c", "core.fsmonitor=false", *args], env=environment(), capture_output=True,
                          text=True, encoding="utf-8", errors="surrogateescape")

def read_class(data: bytes) -> tuple[str, set[str], str]:
    """The name of the class, the names of the classes that it uses, and the name of its source file."""
    def u2(at):
        return struct.unpack_from(">H", data, at)[0]
    def u4(at):
        return struct.unpack_from(">I", data, at)[0]
    if data[:4] != b"\xca\xfe\xba\xbe":
        raise ValueError("no class file")
    texts, classes, at, number = {}, {}, 10, 1
    while number < u2(8):
        tag = data[at]
        if tag == 1:
            texts[number] = data[at + 3:at + 3 + u2(at + 1)].decode("utf-8", "replace")
            at += 3 + u2(at + 1)
        else:
            if tag == 7:
                classes[number] = u2(at + 1)
            at += SIZE[tag]
            number += tag in (5, 6)   # long and double take two numbers
        number += 1
    own = texts[classes[u2(at + 2)]]
    at += 8 + 2 * u2(at + 6)   # flags, names of the class and its parent, interfaces
    for _ in range(2):   # fields and methods
        members, at = u2(at), at + 2
        for _ in range(members):
            attributes, at = u2(at + 6), at + 8
            for _ in range(attributes):
                at += 6 + u4(at + 2)
    source, attributes, at = None, u2(at), at + 2
    for _ in range(attributes):
        if texts[u2(at)] == "SourceFile":
            source = texts[u2(at + 6)]
        at += 6 + u4(at + 2)
    # a text is either the name of a class entry, or a descriptor or signature: "Ljavax/A;" isn't a package "Ljavax"
    names = {texts[c] for c in classes.values()}
    used = {name for name in names if not name.startswith("[")}
    used |= {found for text in texts.values() if ";" in text for found in TYPE.findall(text)}
    # Eclipse doesn't list the outer class of a nested one that stands only in a descriptor
    used |= {name[:at] for name in used for at, char in enumerate(name) if char == "$"}
    source = source or own.rpartition("/")[2].split("$")[0] + ".java"
    return own.replace("/", "."), {name.replace("/", ".") for name in used}, source

OTHER_LANGUAGES = (".kt", ".groovy", ".scala")
# from these and from OpenAPI files, a build makes classes
MADE_FROM = (".proto", ".wsdl", ".xsd", ".avsc", ".avdl", ".thrift", ".g4", ".graphqls", *OTHER_LANGUAGES)
# a key at the start of a line, or after { or a comma
OPENAPI = re.compile(r"""(?:^|[{,])\s*["']?(?:openapi|swagger)["']?\s*:\s*["']?\d""", re.M)
RESOURCES = re.compile(r"(^|/)src/[^/]+/resources/")   # copied, never compiled

def makes_classes(path: Path) -> bool:
    suffix = path.suffix.lower()
    if suffix not in (".yml", ".yaml", ".json"):
        return suffix in MADE_FROM
    try:
        return bool(OPENAPI.search(read(path)))
    except FileNotFoundError:
        return False
    except OSError:   # it may be a contract
        return True

def read_pom(pom: str) -> tuple[str, bool]:
    """The packaging of a module, and whether it names a plugin that may be a generator: Ant, or one that isn't Maven's own."""
    try:
        project = ElementTree.fromstring(pom)
    except ElementTree.ParseError:
        return "jar", True
    generates = any(plugin.findtext("{*}groupId", "").strip() not in ("", "org.apache.maven.plugins")
                    or plugin.findtext("{*}artifactId", "").strip() == "maven-antrun-plugin"
                    for plugin in project.iterfind(".//{*}plugin"))
    return project.findtext("{*}packaging", "jar").strip(), generates

def read_classes(root: Path, repo: str, listed: list[str], java: list[str], texts: dict,
                 links: dict, defined: dict) -> tuple[list[str], list[str]]:
    """For each source of a compiled class, add the classes that it uses to `links` and its own classes to `defined`.
    Returns the files that aren't compiled since their last change, and the damaged class files."""
    folder = root / repo
    modules = {file[:-len("pom.xml")] for file in listed if file.rpartition("/")[2] == "pom.xml"}
    def module_of(file):
        parts = file.split("/")[:-1]
        above = ("".join(part + "/" for part in parts[:n]) for n in range(len(parts), -1, -1))
        return next((module for module in above if module in modules), None)
    by_name, packages = {}, {}
    for file in java:
        by_name.setdefault(file.rpartition("/")[2], []).append(file)
        packages[file] = package(texts[f"{repo}/{file}"])

    compiled, damaged = {}, []   # source -> the time of its newest class
    built = {module: set() for module in modules}   # the Java files that its classes can come from
    for module in modules:
        generated = None   # listed once: a module can have thousands of generated classes
        for side in ("classes", "test-classes"):
            for path in (folder / module / "target" / side).rglob("*.class"):
                try:
                    data = path.read_bytes()
                    own, used, source = read_class(data)
                    time = path.stat().st_mtime_ns
                except (OSError, ValueError, KeyError, IndexError, struct.error):
                    damaged.append(path.relative_to(folder).as_posix())
                    continue
                if b"java/lang/Error" in data and b": \n\t" in data:   # Eclipse puts its messages in place of what it can't compile
                    damaged.append(path.relative_to(folder).as_posix())
                of_package = own.rpartition(".")[0]
                directory = "".join(part + "/" for part in of_package.split(".") if part)
                built[module] |= {directory + source, directory + own.rpartition(".")[2] + ".java"}
                # a package behind an annotation on the same line isn't read
                fits = [file for file in by_name.get(source, []) if packages[file] == of_package
                        or not packages[file] and ("/" + file).endswith("/" + directory + source)]
                def closest(file):   # first of its own side, then in the folder of its package
                    return (("/src/test/" in "/" + file) != (side == "test-classes"),
                            not ("/" + file).endswith("/" + directory + source), file)
                file = min((f for f in fits if module_of(f) == module), key=closest, default=None)
                if not file:
                    if generated is None:
                        generated = {}
                        for made in (folder / module / "target").glob("generated*/**/*.java"):
                            generated.setdefault(made.name, []).append(made)
                    made = next((m for m in generated.get(source, []) if m.as_posix().endswith("/" + directory + source)), None)
                    file = made.relative_to(folder).as_posix() if made else min(
                        fits, key=closest, default=path.relative_to(folder).as_posix())
                name = f"{repo}/{file}"
                links.setdefault(name, set()).update(used)
                defined.setdefault(name, set()).add(own)
                compiled[file] = max(compiled.get(file, 0), time)

    stale = []
    for file in java:
        if RESOURCES.search(file) or re.search(r"(^|/)\.mvn/", file):
            continue
        if file not in compiled:
            # nothing to compile: comments, a package and imports, as in most package-info.java
            code = re.sub(rf"//[^\n]*|{COMMENT}", " ", texts[f"{repo}/{file}"])
            if re.sub(r"\b(?:package|import)\s[^;]*;|;", " ", code).strip():
                stale.append(file)
        elif (folder / file).stat().st_mtime_ns > compiled[file]:
            stale.append(file)

    files = {}   # module -> its files, worked out once
    for file in listed:
        files.setdefault(module_of(file), []).append(file)
    for module in modules:   # what a build makes: a generated file without its class, or all that a module can be made from
        target = folder / module / "target"
        for path in target.glob("generated*/**/*.java"):
            file, parts = path.relative_to(folder).as_posix(), path.relative_to(target).parts
            if (path.name == "package-info.java" or "/src/test/" in file or RESOURCES.search(file)
                    or any("/".join(parts[at:]) in built[module] for at in range(len(parts)))):
                continue
            try:   # some generators write it outside the folder of its package
                declared = f"{package(read(path)).replace('.', '/')}/{path.name}"
            except OSError:   # it may be without its class
                declared = None
            if declared not in built[module]:
                stale.append(file)
        if not built[module]:
            packaging, generates = read_pom(texts.get(f"{repo}/{module}pom.xml", ""))
            if packaging not in ("pom", "ear"):
                # "mvn package" leaves this folder, an editor doesn't. Without a class then, none is made from the contracts
                packaged = (target / "maven-archiver").is_dir()
                copied = {path.name for side in ("classes", "test-classes") for path in (target / side).rglob("*")}
                for file in files.get(module, []):
                    # an editor that can't compile these copies them, and removes their classes
                    if file.lower().endswith(OTHER_LANGUAGES):
                        shipped = RESOURCES.search(file)
                    else:
                        shipped = packaged or not generates and (
                            file.rpartition("/")[2] in copied or file.startswith(f"{module}src/main/webapp/"))
                    if not shipped and makes_classes(folder / file):
                        stale.append(file)
    return sorted(set(stale)), sorted(damaged)   # a generated file that Git lists is found twice

def search_repository(root: Path, repo: str, texts: dict, links: dict, defined: dict) -> list[str]:
    """Add the text of every file to search to `texts`, read the compiled classes,
    and return why the answer may miss something here."""
    folder = root / repo
    if not folder.is_dir():
        return ["in company.toml, but there is no such folder"]
    top = git(folder, "rev-parse", "--show-toplevel")
    if top.returncode and "not a git repository" not in top.stderr:
        return [f"Git failed: {top.stderr.strip()}"]
    if top.returncode or not os.path.samefile(top.stdout.rstrip("\n"), folder):
        return ["not a Git repository, so its files can't be listed"]
    listed = git(folder, "ls-files", "-co", "--exclude-standard", "-z")
    if listed.returncode:
        return [f"Git failed: {listed.stderr.strip()}"]

    deleted = git(folder, "ls-files", "-d", "-z")
    if deleted.returncode:
        return [f"Git failed: {deleted.stderr.strip()}"]
    deleted = set(deleted.stdout.split("\0"))

    reasons, absent, java = [], 0, []
    listed = [file for file in listed.stdout.split("\0") if file and file not in deleted]
    for file in listed:
        name, path = f"{repo}/{file}", folder / file
        if path.is_dir():   # a submodule, or a repository inside this one
            reasons.append(f"{file.rstrip('/')}/ is a repository or folder of its own, which isn't searched")
            continue
        suffix = path.suffix.lower()
        if suffix not in SEARCHED:
            continue
        try:
            texts[name] = read(path)
        except FileNotFoundError:   # left out as in a sparse checkout, or a path that is too long
            absent += 1
            continue
        except OSError as error:
            reasons.append(f"{file} can't be read: {error.strerror}")
            continue
        if suffix == ".java":
            java.append(file)
    if absent:
        reasons.append(f"{absent} files that Git lists aren't on disk")
    stale, damaged = read_classes(root, repo, listed, java, texts, links, defined)
    # the clean compile for a damaged file clears the others too
    named, reason = (damaged, DAMAGED) if damaged else (stale, STALE)
    if named:
        more = f" and {len(named) - 1} more" if len(named) > 1 else ""
        reasons.append(reason.format(named[0] + more))
    return reasons

def text_of(root: Path, file: str, texts: dict) -> str:
    # generated code isn't among the searched files
    return texts[file] if file in texts else read(root / file) if file.endswith(".java") else ""

def users(names: set[str], root: Path, texts: dict, links: dict, defined: dict, words: dict) -> tuple[set[str], dict]:
    """The files that are the source of one of these classes, and the files that use one of them,
    each with the line of the use and how it is only seen."""
    wanted = {}   # first word of the simple name -> names, so that a file is only searched for names that it can hold
    for name in names:
        # the search for an outer class finds its nested ones too
        if not any(name[:at] in names for at, char in enumerate(name) if char == "$"):
            wanted.setdefault((re.findall(r"\w+", name.rpartition(".")[2]) or [""])[0], []).append(name)

    own = {file: names & classes for file, classes in defined.items() if names & classes}   # file -> its names of these
    for file, source in texts.items():
        if file.endswith(".java"):
            for name in wanted.get((re.findall(r"\w+", file.rpartition("/")[2][:-5]) or [""])[0], []):
                # the end of the path isn't enough: "base.TextUtils" must not pass for "com.acme.base.TextUtils"
                if ("/" + file).endswith("/" + name.replace(".", "/") + ".java") and package(source) == name.rpartition(".")[0]:
                    own.setdefault(file, set()).add(name)

    linked = {file for file, used in links.items() if (used & names) - defined[file]}
    # generated code is only searched for the line, if its classes use one of these
    search_in = texts | {file: text_of(root, file, texts) for file in linked if file not in texts}

    found = {}   # file -> (rank, line): a line before an import
    patterns = {}
    def pattern(word, before):   # the word comes first, so that Python can jump to it
        if (word, before) not in patterns:
            patterns[word, before] = re.compile(rf"{re.escape(word)}(?<!{before}{re.escape(word)})(?!\w)")
        return patterns[word, before]

    for file, source in search_in.items():
        if file not in words:
            words[file] = set(re.findall(r"\w+", source))
        here = [name for word in wanted.keys() & words[file] for name in wanted[word]
                if name not in own.get(file, ())]
        if not here:
            continue
        java = file.endswith(".java")
        if java:
            of_file, single, wildcard = package(source), set(), set()
            for target, star in re.findall(r"^\s*import\s+(?:static\s+)?([\w.]+?)(\s*\.\s*\*)?\s*;", source, re.M):
                (wildcard if star else single).add(target)
        for name in here:
            of_package, _, simple = name.rpartition(".")
            search = []
            if name in source:   # after a dot too, as in logging.level.com.acme.Name
                search.append(pattern(name, r"\w" if of_package else r"[\w.]"))
            if java:
                imported = {target.rpartition(".")[0] for target in single if target.rpartition(".")[2] == simple}
                if of_package in imported or not imported and (of_package in wildcard or of_file == of_package):
                    search.append(pattern(simple, r"[\w.]"))
            for wanted_text in search:
                for match in wanted_text.finditer(source):
                    start = source.rfind("\n", 0, match.start()) + 1
                    rank = 2 if source[start:match.start()].lstrip().startswith("import ") else 1
                    found[file] = min(found.get(file, (3, 0)), (rank, source.count("\n", 0, start) + 1))
                    if rank == 1:
                        break
    uses = {file: (None, "compiled code") for file in linked}
    uses |= {file: (line, None) for file, (_, line) in found.items()}
    return set(own), uses

def is_test(file: str) -> bool:
    return any(part in file for part in ("/src/test/", "/target/test-classes/", "/target/generated-test-"))

def xml_loaders(texts: dict) -> tuple[dict, dict]:
    """For each XML file name: the tests that name it, and the XML files that import it."""
    bases = {file.rpartition("/")[2] for file in texts if file.lower().endswith(".xml")}
    odd = [base for base in bases if not re.fullmatch(r"[\w.$-]+", base)]   # with a space or the like
    named, importers = {}, {}
    for file, source in texts.items():
        if file.endswith(".java") and is_test(file):
            for base in set(re.findall(r"[\w.$-]+\.xml(?![\w-])", source, re.I)) | {b for b in odd if b in source}:
                named.setdefault(base, []).append(file)
        elif file.lower().endswith(".xml"):
            for tag in re.findall(r"<(?:\w+:)?import\s[^>]*>", source):
                for value in re.findall(r"[\"']([^\"']*)[\"']", tag):
                    importers.setdefault(re.split(r"[/:]", value)[-1], []).append(file)
    return named, importers

def loading_tests(xml: str, named: dict, importers: dict) -> list[str]:
    """Tests that name an XML file, or a file that imports it, over any number of imports."""
    seen, todo, tests = {xml}, [xml], []
    while todo:
        base = todo.pop().rpartition("/")[2]
        tests += named.get(base, [])
        more = set(importers.get(base, [])) - seen
        seen |= more
        todo += more
    return tests

def impact(class_name: str, root: Path) -> Answer:
    root, answer = Path(root).resolve(), Answer()
    try:
        repos = [repo["name"] for repo in tomllib.loads(read(root / "company.toml")).get("repo", [])]
    except (OSError, tomllib.TOMLDecodeError, KeyError, TypeError) as error:
        answer.cannot_tell["company.toml"] = f"can't be read: {error!r}"
        return answer
    answer.repos = repos
    if not repos:
        answer.cannot_tell["company.toml"] = 'lists no repository. It needs [[repo]] and name = "<folder>" for each repository'
    texts, links, defined = {}, {}, {}
    for repo in repos:
        reasons = search_repository(root, repo, texts, links, defined)
        if reasons:
            answer.cannot_tell[repo] = "; ".join(reasons)
    for other in sorted(root.iterdir()):
        if other.name not in repos and (reason := unlisted(other, root, repos)):
            answer.cannot_tell[other.name] = reason

    answer.searched = bool(texts)
    words = {}
    own, first = users({class_name}, root, texts, links, defined, words)
    if not own:
        answer.cannot_tell[class_name] = "no class of this name in these repositories"

    found = {}   # file -> (line, through)
    named, importers = xml_loaders(texts)
    def through_xml(files):
        for xml in sorted(f for f in files if f.lower().endswith(".xml")):
            for test in loading_tests(xml, named, importers):
                found.setdefault(test, (None, xml.rpartition("/")[2]))

    through_xml(first)
    # the second step starts from every class of the first, tests included
    start = {*first, *found}
    classes = {f"{package(text_of(root, file, texts))}.{Path(file).stem}".lstrip(".")
               for file in start if file.endswith(".java") and Path(file).name != "package-info.java"}
    classes |= {name for file in start for name in defined.get(file, ()) if not name.endswith("-info")}
    second = users(classes, root, texts, links, defined, words)[1] if classes else {}
    through_xml(second)
    direct = {file: use for file, use in second.items() if is_test(file)} | first
    found |= direct   # a direct use wins over one through XML
    for file in own:
        found.pop(file, None)

    for name, (line, through) in found.items():
        repo, _, file = name.partition("/")
        if name not in texts:   # below target: generated, or what is left of a deleted class
            kind = "generated"
        else:
            kind = "test" if is_test(name) else SEARCHED[Path(name).suffix.lower()]
        answer.uses.append(Use(kind, repo, file, line, through))
    answer.uses.sort(key=lambda u: (KINDS.index(u.kind), u.repo, u.file))
    return answer

def main() -> int:
    os.environ["NoDefaultCurrentDirectoryInExePath"] = "1"   # or Windows would start a git.exe from the current folder
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    name, root = sys.argv[1], find_root()
    answer = impact(name, root) if root else Answer(cannot_tell={
        "company.toml": 'there is none here or above. It needs [[repo]] and name = "<folder>" for each repository'})
    if root:
        answer.cannot_tell |= unsearched_checkout(root, answer.repos)
    counts = [f"Files that use it: {len(answer.uses)}."] if answer.searched else []
    counts += [f'Entries under "Can\'t tell": {len(answer.cannot_tell)}.'] if answer.cannot_tell else []
    print(f"{name}\n{' '.join(counts)}\n")   # at the top, because an agent's tool may cut off the end of a long answer
    if answer.uses:
        print("Used by")
        for use in answer.uses:
            line = f":{use.line}" if use.line else ""
            through = f", through {use.through}" if use.through else ""
            print(f"  {use.kind:<9} {use.repo:<13} {use.file}{line}{through}")
    elif answer.searched:
        print("No use found.")
    if answer.cannot_tell:
        print("Can't tell")
        for what, reason in answer.cannot_tell.items():
            print(f"  {what:<20} {reason}")
    print(LIMITS)
    return 3 if answer.cannot_tell else 0

if __name__ == "__main__":
    sys.exit(main())
