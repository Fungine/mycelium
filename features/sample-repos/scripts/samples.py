"""Copies the sample repositories to a folder, turns each into a Git repository of its own and builds them."""
import argparse, hashlib, json, os, shutil, stat, subprocess, sys, tempfile, tomllib
from pathlib import Path

FEATURE = Path(__file__).resolve().parents[1]
SOURCES = FEATURE / "repos"
MARKER = ".sample-repos"
DEFAULT = Path(tempfile.gettempdir()) / "sample repos"
OWN = ".m2/com/acme/fixture"   # what the samples' own builds install to

def answer_key() -> dict:
    return tomllib.loads((FEATURE / "answer-key.toml").read_text(encoding="utf-8"))

def create(target: Path, names: list[str] | None = None) -> None:
    target = Path(target).resolve()
    known = {repo["name"]: repo for repo in answer_key()["repo"]}
    full = names is None
    names = [known[name]["name"] for name in (known if names is None else names)]   # a typo must fail before anything is deleted
    if target.exists() and any(target.iterdir()) and not (target / MARKER).exists():
        raise SystemExit(f"{target} isn't empty and wasn't made by this script")
    target.mkdir(parents=True, exist_ok=True)
    state = _state(target)
    state.pop("done", None)
    for name in names:
        state.get("built", {}).pop(name, None)
    _save(target, state)   # first, so that a run that broke off can be repeated and never looks complete
    own = target / OWN
    if full and own.exists():
        _remove(own)   # or a sample could be built against a leftover of the last build
    # Maven looks upwards for .mvn: this keeps every mvn run in the samples out of the developer's own ~/.m2
    _maven_config(target, f"-Dmaven.repo.local={(target / '.m2').as_posix()}")
    for name in names:
        folder = target / name
        if folder.exists():
            _remove(folder)
        shutil.copytree(SOURCES / name, folder)
        _commit(folder)

def copy(target: Path) -> Path:
    source, target = ensure(), Path(target).resolve()
    # without the marker, no run of this script ever replaces the copy
    shutil.copytree(source, target, ignore=shutil.ignore_patterns(".m2", MARKER, "index.lock"))
    # installs stay in the copy, so the original stays intact; downloads are read from the original
    _maven_config(target, f"-Dmaven.repo.local={(target / '.m2').as_posix()}",
                  f"-Dmaven.repo.local.tail={(source / '.m2').as_posix()}")
    return target

def maven(folder: Path, *args: str) -> subprocess.CompletedProcess:
    mvn = shutil.which("mvn")
    if not mvn:
        raise SystemExit("Maven 3.9 was not found. Put its bin folder on the PATH.")
    print(f"{folder.name}: mvn {' '.join(args)}", file=sys.stderr)   # a build takes minutes
    # Maven's output isn't always in the encoding that Python expects
    return subprocess.run([mvn, "-B", "-q", "-ntp", *args], cwd=folder, capture_output=True, text=True, errors="replace")

def build(target: Path, names: list[str] | None = None) -> dict[str, bool]:
    target = Path(target).resolve()
    known = {repo["name"]: repo for repo in answer_key()["repo"]}
    repos = [known[name] for name in sorted(known if names is None else names, key=list(known).index)]   # build order
    results = {}
    before = os.environ.get("ORDERS_DB_URL")
    os.environ["ORDERS_DB_URL"] = "jdbc:h2:mem:orders"
    try:
        for repo in repos:
            name = repo["name"]
            done = maven(target / name, "install", "-Pintegration-tests")
            results[name] = done.returncode == 0
            if results[name] != repo["builds"]:
                # stderr, because it never fails on characters that the console can't show
                if repo["builds"]:
                    tail = "\n".join((done.stdout + done.stderr).splitlines()[-30:])
                    print(f"{name} failed to build:\n{tail}", file=sys.stderr)
                else:
                    print(f"{name} built, although it shouldn't", file=sys.stderr)
    finally:
        if before is None:
            del os.environ["ORDERS_DB_URL"]
        else:
            os.environ["ORDERS_DB_URL"] = before
    state = _state(target)
    state["built"] = state.get("built", {}) | results
    if (target / MARKER).exists():   # a copy stays without one
        _save(target, state)
    return results

def ensure(target: Path | None = None) -> Path:
    target = Path(target or DEFAULT).resolve()
    done, files = _state(target).get("done"), _files(target)
    if done:
        # before the hash is compared, so that newer samples never replace somebody's edits either
        edited = [name for name, time in files.items()
                  if done["files"].get(name) != time and not {"target", ".m2"} & set(name.split("/"))]
        if edited:
            raise SystemExit(f'{target / min(edited)} was edited. Save what you still need, also commits and stashes, then replace the samples: samples.py "{target}"')
    if not done or done["hash"] != _digest() or not done["files"].items() <= files.items():
        wrong = _full_run(target)
        if wrong:
            raise SystemExit(f"These sample repositories didn't build as the answer key says: {', '.join(wrong)}")
    return target

def _full_run(target: Path) -> list[str]:
    digest = _digest()   # before copying, so that a source changed during the build is built again
    create(target)
    wrong = _wrong(build(target))
    if not wrong:
        _save(target, _state(target) | {"done": {"hash": digest, "files": _files(target)}})
    return wrong

def _wrong(results: dict[str, bool]) -> list[str]:
    return [repo["name"] for repo in answer_key()["repo"] if results.get(repo["name"], repo["builds"]) != repo["builds"]]

def _state(target: Path) -> dict:
    try:
        return json.loads((target / MARKER).read_text(encoding="utf-8"))
    except (FileNotFoundError, ValueError):   # no marker yet, or one that was cut off while being written
        return {}

def _save(target: Path, state: dict) -> None:
    (target / MARKER).write_text(json.dumps(state), encoding="utf-8")

def _files(target: Path) -> dict[str, int]:
    """Every file of the samples, with the time of its last change."""
    folders = [".mvn", OWN, *(repo["name"] for repo in answer_key()["repo"])]
    # Git writes these although nobody changed anything: the index and its lock on a look, FETCH_HEAD on a fetch
    return {path.relative_to(target).as_posix(): path.stat().st_mtime_ns
            for folder in folders for path in (target / folder).rglob("*") if not (".git" in path.parts and path.name in ("index", "index.lock", "FETCH_HEAD")) and path.is_file()}

def _maven_config(target: Path, *lines: str) -> None:
    (target / ".mvn").mkdir(exist_ok=True)
    (target / ".mvn" / "maven.config").write_text("".join(f"{line}\n" for line in lines), encoding="utf-8")

def _digest() -> str:
    digest = hashlib.sha256()
    for path in [*sorted(SOURCES.rglob("*")), FEATURE / "answer-key.toml", Path(__file__)]:
        if path.is_file():
            content = path.read_bytes()
            digest.update(f"{path.resolve().relative_to(FEATURE).as_posix()}\0{len(content)}\0".encode() + content)
    return digest.hexdigest()

def _remove(folder: Path) -> None:
    # Git marks its objects read-only, and Windows can't delete such files
    inside = folder.resolve()
    for path in folder.rglob("*"):
        if path.is_file() and path.resolve().is_relative_to(inside):   # a link can lead to somebody else's files
            path.chmod(path.stat().st_mode | stat.S_IWRITE)
    shutil.rmtree(folder)

def _commit(folder: Path) -> None:
    author = {f"GIT_{who}_{what}": value for who in ("AUTHOR", "COMMITTER")
              for what, value in (("NAME", "Sample"), ("EMAIL", "sample@example.invalid"))}
    # inherited GIT_DIR and the like (set for hooks) win over -C and would write into the caller's repository
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("GIT_")} | author
    def git(*args):
        subprocess.run(["git", "-C", str(folder), *args], env=env, check=True)
    git("init", "-q", "-b", "main")
    git("config", "core.autocrlf", "false")
    git("config", "commit.gpgsign", "false")
    # the developer's hooks could stop the commit, and their ignore rules could leave files out
    git("config", "core.hooksPath", "/dev/null")
    git("config", "core.excludesFile", "")
    git("config", "core.splitIndex", "false")   # or Git changes a listed file even when somebody only looks
    (folder / ".git" / "info").mkdir(exist_ok=True)
    (folder / ".git" / "info" / "exclude").write_text("target/\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "Sample repository")

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", type=Path, help='default: "sample repos" in the temp folder')
    parser.add_argument("--only", nargs="+", metavar="NAME", choices=[repo["name"] for repo in answer_key()["repo"]])
    parser.add_argument("--no-build", action="store_true")
    args = parser.parse_args()
    target = Path(args.folder or DEFAULT).resolve()
    if args.only is None and not args.no_build:
        wrong = _full_run(target)
    else:
        create(target, args.only)
        wrong = [] if args.no_build else _wrong(build(target, args.only))
    # stderr, as in build: the folder's name may have characters that the console can't show
    print(f"These didn't do what the answer key says: {', '.join(wrong)}" if wrong else f"Ready: {target}", file=sys.stderr)
    return 1 if wrong else 0

if __name__ == "__main__":
    sys.exit(main())
