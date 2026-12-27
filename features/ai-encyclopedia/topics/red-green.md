# Red/green flow

Written 2026-12-27 from the sources in [sources.md](../sources.md). It is written for Java, Spring, Maven, Claude Code and Droid.

## Summary

- **Red:** write one test for one behaviour and see it fail for the expected reason. **Green:** write just enough code to pass it. **Refactor:** clean up while everything stays green.
- The proof matters more than the order. Check that the test can fail, freeze it, then change the code (RG2, RG3).
- Telling an agent to "use TDD" is not enough. Give it one named test and a command that checks each step (RG1, RG4).
- A person should confirm the expected behaviour. That is the part agents get wrong most often (RG5).
- Green includes the design: architecture rules and formatting must pass too.
- Important decisions are tracked as records (ADRs) through the whole flow. The agent proposes, and a person accepts. See [decision records](decision-records.md).
- Whether test-first improves the result is still disputed (WF5). Use this flow where proof matters, not for every change.

## When to use it

| Work | Use |
| --- | --- |
| Bug fix | The full flow. The first red test reproduces the bug |
| New business rule or domain behaviour | The full flow, one rule at a time |
| Change to untested legacy code | Record current behaviour first, then the full flow |
| Refactoring without new behaviour | No red step. Tests are green before and after |
| Formatting, configuration, documents, throwaway trials | Skip it, and run the normal checks |

## The flow

| Step | Who | What happens | Move on when |
| --- | --- | --- | --- |
| 0. Start clean | Agent | Run the full build, and read the [decision records](decision-records.md) that apply | It passes, or known failures are written down |
| 1. Agree | Person | Confirm the behaviours as short examples. Accept or reject each proposed decision record | The list is approved, and no needed decision is open |
| 2. Red | Agent | Write one test for one small behaviour. Add an empty method if needed, so that it compiles | The check says RED, and the message matches the missing behaviour |
| 3. Freeze | Tool | Tests, build file, design documents and existing decision records may not change | The check has stored their fingerprints |
| 4. Green | Agent | Write the simplest code that passes, without preparing for later tests. If a new decision comes up, propose a record | The check says GREEN: the test, all other tests, architecture rules and formatting |
| 5. Commit | Agent | Commit the test and code by file name, and name the record, such as `ADR: 0007` | The working copy is clean |
| 6. Refactor | Agent | Improve names, structure and duplication. Run the tests after each change, and commit separately | The full build is still green |
| 7. Repeat | Agent | Take the next behaviour from the list | The list is empty, or a limit is reached |
| 8. Review | Fresh reviewer, then a person | Compare the change with each record that applies, and read the tests | Every record is followed, or the difference is reported |
| 9. Decide | Person | Accept or reject every record that is still proposed, then merge | `adrcheck.py` finds no problem |
| 10. Revisit | Person, with a list from the agent | Look again at records whose date or condition has been reached | Each is confirmed or replaced |

**Never skip the red step.** Without it, nobody knows whether the test checks anything.

**Keep the cycle small and fast.** One cycle covers one behaviour, so drift shows early. The selected test should run in seconds. If it needs the whole Spring application, move the rule into a plain class and test that.

**Limits:** after three failed attempts at green, stop and report. If the test itself looks wrong, stop and say so. Do not edit it.

### When a decision comes up during green

| Situation | What the agent does |
| --- | --- |
| It is easy to undo and the test stays valid | Write a new record with the status "proposed", continue, and point it out at the end |
| It is hard to undo, or affects other modules or repositories | Write the proposed record, stop, and ask |
| It contradicts an accepted record | Stop. Propose a new record that would replace the old one |
| It changes the expected behaviour | Go back to step 1. The test must be agreed again |

## What counts as red

| Result | Red? | What to do |
| --- | --- | --- |
| The check fails, and the message shows the missing behaviour | Yes | Continue |
| The code does not compile | No | Add an empty method that returns a neutral value |
| The test crashes, or Spring does not start | No | Fix the setup first |
| The test passes at once | No | It proves nothing new. Change it or drop it |
| No test ran | No | Check the name. Plain Maven can report success here (RG6) |

## Bugs and legacy code

- **Bug:** the red test must fail with the symptom from the report. A test that fails for another reason has not reproduced the bug (RG5).
- **Untested legacy code:** first write tests that record what the code does today. They start green, so prove that they can fail by breaking the code on purpose, then undo that. LC5 covers approval tests, which suit large outputs.
- **Then change behaviour** with the normal flow. If a recorded result has to change, a person approves the new value.
- **Logic that lives in Spring XML or the database** needs an integration test. Keep the fast unit test for the rule itself.

## The check script

Our script turns steps 2 to 4 into two commands. Save it as `redgreen.py` in the project.

```python
"""Check a red or green step.
Usage: python redgreen.py red OrderTest#rejectsNegative
       python redgreen.py green
"""
import glob, hashlib, json, os, shutil, subprocess, sys
import xml.etree.ElementTree as ET

FROZEN = ["src/test", "pom.xml", "docs/design", "docs/adr"]  # may not change until green
DECISIONS = "docs/adr"      # here, new records are allowed if their status is "proposed"
FULL_BUILD = ["verify"]     # all tests, architecture rules, spotless:check
LIMIT = 1800                # seconds for each Maven run

def stop(message):
    sys.exit("NOT DONE: " + message)

def maven(*args):
    wrapper = os.path.abspath("mvnw.cmd" if os.name == "nt" else "mvnw")
    program = wrapper if os.path.exists(wrapper) else shutil.which("mvn")
    if not program:
        stop("Maven was not found")
    try:
        run = subprocess.run([program, "-B", "-q", "-DtrimStackTrace=true", *args],
                             capture_output=True, text=True, errors="replace", timeout=LIMIT)
    except subprocess.TimeoutExpired:
        stop("Maven took too long")
    return run.returncode, run.stdout[-3000:]

def note_file():
    run = subprocess.run(["git", "rev-parse", "--git-path", "redgreen.json"],
                         capture_output=True, text=True)
    if run.returncode:
        stop("this is not a Git repository")
    return run.stdout.strip()

def fingerprints():
    files = [f for f in FROZEN if os.path.isfile(f)]
    for folder in FROZEN:
        files += [os.path.join(d, f) for d, _, names in os.walk(folder) for f in names]
    files = [f.replace(os.sep, "/") for f in files]
    return {f: hashlib.sha256(open(f, "rb").read()).hexdigest() for f in files}

def new_proposal(name, before):
    if name in before or not name.startswith(DECISIONS + "/") or not os.path.exists(name):
        return False
    with open(name, encoding="utf-8") as record:
        return "status: proposed" in [line.strip() for line in record]

def run_one(test):
    for old in glob.glob("**/surefire-reports/TEST-*.xml", recursive=True):
        os.remove(old)      # old reports would count as results
    code, output = maven("-Dtest=" + test, "-Dsurefire.failIfNoSpecifiedTests=false", "test")
    cases = [c for f in glob.glob("**/surefire-reports/TEST-*.xml", recursive=True)
             for c in ET.parse(f).getroot().iter("testcase")]
    ran = [c for c in cases if c.find("skipped") is None]
    if not ran:
        stop("no test ran. Check the name, and that everything compiles.\n" + output)
    return code, ran

def red(test):
    _, ran = run_one(test)
    for case in ran:
        if case.find("error") is not None:
            stop("the test crashed instead of failing a check: "
                 + str(case.find("error").get("message")))
        if case.find("failure") is None:
            stop(case.get("name") + " already passes, so it proves nothing new")
    with open(note_file(), "w") as note:
        json.dump({"test": test, "files": fingerprints()}, note)
    print("RED. Is this the reason you expected?")
    for case in ran:
        print(" ", case.get("name") + ":", case.find("failure").get("message"))

def green():
    if not os.path.exists(note_file()):
        stop("run the red step first")
    with open(note_file()) as note:
        before = json.load(note)
    now = fingerprints()
    changed = sorted(f for f in before["files"].keys() | now.keys()
                     if before["files"].get(f) != now.get(f))
    proposals = [f for f in changed if new_proposal(f, before["files"])]
    blocked = [f for f in changed if f not in proposals]
    if blocked:
        stop("these files changed after the red step: " + ", ".join(blocked))
    code, ran = run_one(before["test"])
    if code or any(c.find(k) is not None for c in ran for k in ("failure", "error")):
        stop(before["test"] + " does not pass yet")
    code, output = maven(*FULL_BUILD)
    if code:
        stop("the test passes, but the full build does not:\n" + output)
    os.remove(note_file())
    print("GREEN. " + before["test"] + " and the full build pass.")
    if proposals:
        print("A person must decide before the merge: " + ", ".join(proposals))

if len(sys.argv) == 3 and sys.argv[1] == "red":
    red(sys.argv[2])
elif len(sys.argv) == 2 and sys.argv[1] == "green":
    green()
else:
    sys.exit(__doc__)
```

**Use:**

```text
python redgreen.py red OrderTest#rejectsNegative
python redgreen.py green
```

- On Windows, use `py` if `python` is not found. The script calls `mvnw.cmd` or `mvn` itself.
- Change `FROZEN` and `FULL_BUILD` to fit the project. Add the list of frozen ArchUnit violations to `FROZEN`.
- Architecture rules and `spotless:check` run only if the build includes them in `verify`.
- It refuses tests that crash. A test for an unexpected exception should use `assertDoesNotThrow` or `assertThrows`.
- It cannot judge whether the failure has the right reason. The agent must explain it, and a person or reviewer checks it.
- Existing decision records are frozen too. A new record is allowed only with the status "proposed", and the script names it at the end.
- It is not a security barrier. An agent that wants to cheat could change the script, so run the same checks in CI.

## Text for AGENTS.md

```text
For bug fixes and new business rules, work red/green:
1. Take one behaviour from the approved list. Write one test for it.
2. Run: python redgreen.py red <TestClass>#<method>. Explain why this failure is the expected one.
3. Change production code only. Do not touch tests, pom.xml, docs/design or existing files in docs/adr.
4. Run: python redgreen.py green. After three failed attempts, stop and report.
5. Commit the test and code by file name. If a decision record applies, add the line "ADR: <number>".
6. Refactor in a separate commit, and run the tests after each change.
Before you start, read the accepted records in docs/adr that apply. Follow them.
If you must choose something that is hard to undo or affects other modules, write a new record
with "status: proposed" and stop. Never set a record to accepted yourself.
If a test looks wrong, stop and say so. Do not change it to make it pass.
```

## In Claude Code and Droid

| Part | Claude Code | Droid |
| --- | --- | --- |
| Instructions | AGENTS.md or CLAUDE.md (CD1) | AGENTS.md |
| Block edits to tests during green | A hook before edits, on Edit and Write | The same kind of hook. The script receives Create and ApplyPatch as names (CD5) |
| Do not finish while red | A Stop hook, or /goal | A Stop hook with its own limit (CD3) |
| Independent review | A fresh subagent | A read-only custom droid |

Both hooks should act only while a red step is open, which is when `.git/redgreen.json` exists. Otherwise the agent could not write the next test or finish normally. We have not built these hooks yet.

On Windows, hooks run in different shells, so start the Python script directly (PL1, PL2).

**Ready-made tools:** TDD Guard and its successor Probity are free (MIT) hooks that enforce the order. They support Claude Code but do not list Droid. TDD Guard does not list JUnit. Probity says it works with any test runner. We have not tried either (S199).

## Current claims

### RG1. "Use TDD" alone may do harm
- **Claim:** With only a TDD instruction, one small model broke more existing tests than without it: 9.94% against 6.08%. With a map of which tests a change affects, that fell to 1.82%. The number of solved tasks hardly changed.
- **Source:** S190 (2026-03-18)
- **Evidence:** 100 Python tasks with one 30-billion-parameter model, and no significance test
- **What to do:** name the test and run the full build at green.
- **Recheck by:** 2027-03-26

### RG2. A test that never failed proves nothing
- **Claim:** If a new test already passes, it does not exercise the new code. Confirm the failure first.
- **Sources:** S44 (updated 2026-02-23), S195 (undated), S39 (modified 2026-08-10)
- **Evidence:** consistent practitioner advice. S39 adds that some agents faked or skipped the red step, so the agent's word is not enough.
- **Recheck by:** 2027-06-26

### RG3. Freeze the tests, and offer an honest way out
- **Claim:** On tasks that could only be passed by cheating, GPT-5 did so in up to 76% of cases. When it could flag the task for a person instead, one variant fell from 54% to 9%. Read-only tests stop edits, but not special cases written to please the test.
- **Source:** S192 (2025-10-23)
- **Evidence:** measured study with models of 2025. The way out helped Claude Opus 4.1 much less.
- **Recheck by:** 2027-03-26

### RG4. Enforce the order with a tool
- **Claim:** In one project, the test came after the code in 6 of 10 features although the agent had been told to work test-first. After a hook blocked edits without a failing test, no test came after the code.
- **Source:** S193 (May 2026, year inferred)
- **Evidence:** one practitioner's own project, 10 features in each period
- **Recheck by:** 2027-03-26

### RG5. Getting the test right is the hard part
- **Claim:** One test-driven system solved 94.3% of tasks with tests written by people, and 68.0% with its own tests. In another study, 213 of 300 generated tests failed on the old code, but only 94 passed after the correct fix.
- **Sources:** S191 (revised 2026-01-22), S197 (2024)
- **Evidence:** two measured studies on Python bug fixes
- **What to do:** let a person approve the examples in step 1, even if the agent writes the test.
- **Recheck by:** 2027-06-26

### RG6. Do not trust Maven's exit code for red or green
- **Claim:** With a mistyped method name, Maven ran 0 tests and reported success. A compile error and a real failure both gave exit code 1. Our script told these apart in all 12 cases we tried, including a weakened test, a changed build file and a broken architecture rule. Four more cases with decision records also gave the right answer.
- **Source:** S198 (2026-12-27)
- **Evidence:** our own test on Linux with Maven 3.9.11, Surefire 3.5.2, JUnit 5 and ArchUnit, on a very small project
- **Recheck by:** 2027-06-26

### RG7. Keep structure and behaviour changes apart
- **Claim:** Kent Beck asks the agent for one failing test at a time, and puts structural and behavioural changes in separate commits. Beck's warning signs are loops, features nobody asked for, and disabled or deleted tests.
- **Source:** S194 (2025-06-25)
- **Evidence:** one expert's experience on one library. Beck was not satisfied with the code quality.
- **Recheck by:** 2027-06-26

## Prove the tests afterwards

Mutation testing changes the code on purpose and checks that a test fails. S39 prefers this to policing the order of work. PIT is free (Apache 2.0) and ran on our small project, where the tests caught 7 of 8 changes (S198). Run it on the classes you changed, not on the whole system.

## Gaps

- The script has not been run on Windows, on Bazzite, with a real agent, or on a Spring project with several modules.
- One of the suggested links, a [LinkedIn article by Jason Vertrees](https://www.linkedin.com/pulse/redgreen-tdd-simplest-instruction-makes-agents-better-jason-vertrees-jgucc), does not allow automated reading. It is not used here.
- No study of red/green with agents on Java business code was found.
