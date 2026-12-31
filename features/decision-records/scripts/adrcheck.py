"""Check the decision records before a merge, and list the ones to revisit.
Usage: python adrcheck.py [branch to compare with, default origin/main]
"""
import datetime, glob, os, re, subprocess, sys

FOLDER = "docs/adr"
STATUS = re.compile(r"proposed|accepted|rejected|deprecated|superseded by ADR-(\d{4})")
MAY_CHANGE = ("status:", "review-by:")   # everything else in an accepted record is fixed
# keeps each byte that isn't UTF-8: with "replace", a changed umlaut in an old file would compare as equal
BYTES = "surrogateescape"

def git(*args):
    # inside a Git hook, the GIT_* variables would point at the wrong repository
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("GIT_")}
    run = subprocess.run(["git", *args], env=env, capture_output=True, text=True, encoding="utf-8", errors=BYTES)
    if run.returncode:
        sys.exit(f"can't tell: git {' '.join(args)} failed: {run.stderr.strip()}")
    return run.stdout

def parse(text):
    """Return the fields at the top, the lines at the top as written, and the text below them."""
    text = text.removeprefix("\ufeff").replace("\r\n", "\n")   # Windows tools often add a byte order mark
    parts = text.split("---\n", 2)
    if len(parts) < 3 or parts[0].strip():
        return {}, [], text
    lines = parts[1].splitlines()
    pairs = (line.split(":", 1) for line in lines if ":" in line)
    return {key.strip(): value.strip() for key, value in pairs}, lines, parts[2].strip()

def fixed(record):
    _, lines, body = record
    # as text, not as fields: those lose wrapped values, lines without a colon and repeated names
    return [line for line in lines if not line.startswith(MAY_CHANGE)], body

def is_date(value):
    try:   # fromisoformat also takes 20270630, which wouldn't sort as text
        return datetime.date.fromisoformat(value).isoformat() == value
    except ValueError:
        return False

def check(branch):
    os.chdir(git("rev-parse", "--show-toplevel").rstrip("\n"))
    base = git("merge-base", branch, "HEAD").strip()
    old = {name: parse(git("show", base + ":" + name))
           for name in git("ls-tree", "-r", "-z", "--name-only", base, "--", FOLDER).split("\0")
           if re.fullmatch(FOLDER + r"/[0-9]{4}-[^/]+\.md", name)}   # not in subfolders, like glob below
    now = {}
    for path in sorted(glob.glob(FOLDER + "/[0-9][0-9][0-9][0-9]-*.md")):
        with open(path, encoding="utf-8", errors=BYTES) as record:
            now[path.replace(os.sep, "/")] = parse(record.read())

    problems, revisit, numbers = [], [], {}
    today = datetime.date.today().isoformat()
    for name in now:
        number = os.path.basename(name)[:4]
        if number in numbers:
            problems.append(name + ": number already used by " + numbers[number])
        numbers.setdefault(number, name)
    for name, (fields, _, _) in now.items():
        status = fields.get("status", "")
        match = STATUS.fullmatch(status)
        if not match:
            problems.append(name + ": unknown status '" + status + "'")
        elif match[1] and match[1] not in numbers:
            problems.append(name + ": replaced by ADR-" + match[1] + ", which does not exist")
        if status == "proposed":
            problems.append(name + ": still waits for a person's decision")
        if status == "accepted":
            for field in ("decision-makers", "revisit-when", "review-by"):
                if not fields.get(field):
                    problems.append(name + ": '" + field + "' is empty")
            due = fields.get("review-by")
            if due and not is_date(due):
                problems.append(name + ": 'review-by' is not a date like 2027-06-30")
            elif due and due <= today:
                revisit.append(name + ": review was due on " + due)
    for name, record in old.items():
        if record[0].get("status") == "proposed":
            continue
        if name not in now:
            problems.append(name + ": was deleted. Mark it as superseded or deprecated")
        elif fixed(now[name]) != fixed(record):
            problems.append(name + ": a decided record was rewritten. Write a new one")

    for line in revisit:
        print("REVISIT", line)
    for line in problems:
        print("PROBLEM", line)
    print(len(now), "records,", len(problems), "problems,", len(revisit), "to revisit")
    return 1 if problems else 0

def main():
    os.environ["NoDefaultCurrentDirectoryInExePath"] = "1"   # or Windows would start a git.exe from the current folder
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    try:
        return check(sys.argv[1] if len(sys.argv) > 1 else "origin/main")
    except OSError as error:   # no Git on the PATH, or a record that can't be read
        sys.exit(f"can't tell: {error}")

if __name__ == "__main__":
    sys.exit(main())
