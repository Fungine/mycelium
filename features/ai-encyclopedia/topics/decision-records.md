# Decision records (ADRs)

Written 2026-12-27, updated 2027-01-01, from the sources in [sources.md](../sources.md). An architecture decision record (ADR) is a short file that says what was decided, why, and what follows from it. This page shows how to track them through the [red/green flow](red-green.md).

## Summary

- Write a record for decisions that are hard to undo, affect several parts, or need explaining again and again. Most changes need none.
- The agent may propose a record. **Only a person accepts it.**
- Never rewrite an accepted record. Replace it with a new one, and link the two (AD1).
- Give each record a condition and a date for looking at it again (AD2).
- Where possible, turn the decision into an automatic rule that names the record.

## When to write one

| Write a record | Do not write one |
| --- | --- |
| Boundaries between modules or contexts, and who may call whom | Names, small refactorings, formatting |
| A new framework, library or service | A normal bug fix |
| How data is stored, shared or changed over time | A choice that one file hides completely |
| A deliberate exception to an existing rule | Anything already covered by an accepted record |
| A business rule that was unclear and had to be chosen | A business rule that is already written down elsewhere |

## Life of a record

| Moment in the flow | What happens to records | Who |
| --- | --- | --- |
| Before work (steps 0 and 1) | Read the ones that apply. Propose missing ones | Agent |
| Agreement (step 1) | Accept or reject, and fill in the decision makers | Person |
| Red and green (steps 2 to 4) | Existing records are frozen. New ones may be added as proposed | Agent, checked by script |
| Commit (step 5) | Add `ADR: 0007` to the commit message | Agent |
| Review (step 8) | For each record: followed, broken or cannot tell, with the place in the code | Fresh reviewer |
| Before the merge (step 9) | No record may still be proposed | Person, checked by script |
| Later (step 10) | Confirm it with a new date, or replace it | Person |

**Finding what was done:** `git log --grep "ADR: 0007"` lists every commit made under that decision.

## How it fits with the frozen design documents

- **Design documents** in `docs/design` describe how the system should look now. **Records** in `docs/adr` explain why.
- Both are frozen from red to green, so the agent cannot change the goal to fit its code.
- The one exception is a new record with the status "proposed". It changes nothing until a person accepts it.
- When a record is accepted, update the design document and the architecture rule in a separate commit, before the next red step.

## Template

It follows MADR (S211), a free template (MIT or CC0), with two fields of our own: `revisit-when` and `review-by`. Save it as `docs/adr/0007-short-title.md`. The values are examples.

```text
---
status: proposed
date: 2026-12-27
decision-makers:
revisit-when: totals need more than one currency
review-by: 2027-06-30
---
# Keep SQL out of the shop domain

## Context
What forces this decision? Two to four sentences.

## Options
- Repositories only: clear boundary, more classes.
- SQL in the domain: less code, hard to test.

## Decision
We will reach the database only through repositories.

## Consequences
What becomes easier, what becomes harder.
How sure we are: high, medium or low.

## Confirmation
How we check it: DesignRulesTest.noSql
```

**Status values:** proposed, accepted, rejected, deprecated, or `superseded by ADR-0012`. Keep rejected records, so the same idea is not discussed twice.

## Make the rule name its record

An ArchUnit rule can carry the reason. When it fails, the agent sees which record it broke:

```java
noClasses().that().resideInAPackage("..domain..")
    .should().dependOnClassesThat().resideInAPackage("java.sql..")
    .because("of ADR-0007");
```

In our test, the failure message ended with "because of ADR-0001". The agent can then open that record instead of guessing.

## The check script

Run it before each merge, and on a schedule to find records to revisit. Save it as `adrcheck.py`.

```python
"""Check the decision records before a merge, and list the ones to revisit.
Usage: python adrcheck.py [branch to compare with, default origin/main]
"""
import datetime, glob, os, re, subprocess, sys

FOLDER = "docs/adr"
STATUS = re.compile(r"proposed|accepted|rejected|deprecated|superseded by ADR-(\d{4})")
MAY_CHANGE = {"status", "review-by"}   # everything else in an accepted record is fixed

def git(*args):
    run = subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf-8")
    if run.returncode:
        sys.exit("git failed: " + run.stderr.strip())
    return run.stdout

def parse(text):
    """Return the fields at the top and the text below them."""
    parts = text.replace("\r\n", "\n").split("---\n", 2)
    if len(parts) < 3 or parts[0].strip():
        return {}, text
    pairs = (line.split(":", 1) for line in parts[1].splitlines() if ":" in line)
    return {key.strip(): value.strip() for key, value in pairs}, parts[2].strip()

def fixed(record):
    fields, body = record
    return {k: v for k, v in fields.items() if k not in MAY_CHANGE}, body

base = git("merge-base", sys.argv[1] if len(sys.argv) > 1 else "origin/main", "HEAD").strip()
old = {name: parse(git("show", base + ":" + name))
       for name in git("ls-tree", "-r", "--name-only", base, "--", FOLDER).splitlines()
       if re.search(r"/\d{4}-[^/]+\.md$", name)}
now = {}
for path in sorted(glob.glob(FOLDER + "/[0-9][0-9][0-9][0-9]-*.md")):
    with open(path, encoding="utf-8") as record:
        now[path.replace(os.sep, "/")] = parse(record.read())

problems, revisit, numbers = [], [], {}
today = datetime.date.today().isoformat()
for name, (fields, _) in now.items():
    number = os.path.basename(name)[:4]
    if number in numbers:
        problems.append(name + ": number already used by " + numbers[number])
    numbers.setdefault(number, name)
for name, (fields, _) in now.items():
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
        if fields.get("review-by", "9999") <= today:
            revisit.append(name + ": review was due on " + fields["review-by"])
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
sys.exit(1 if problems else 0)
```

- It reports open proposals, rewritten or deleted records, duplicate numbers, missing fields and links to missing records.
- It lists overdue reviews but does not fail because of them.
- It reads `review-by` only. A person or a reviewer must judge `revisit-when`.
- It cannot tell who accepted a record. Protect `docs/adr` with a required review, for example with a CODEOWNERS file on GitHub.

## Revisit

Run the script on a schedule, for example every three months. For each listed record, the agent collects facts: whether the condition is met, which commits belong to it, and which exceptions exist. The person then has three choices:

1. **Still right:** set a new `review-by` date.
2. **No longer right:** write a new record, and mark the old one as superseded.
3. **No longer relevant:** mark it as deprecated, and remove its rule.

## Current claims

### AD1. Keep old records, and replace instead of rewriting
- **Claim:** An accepted record is not changed when the decision changes. A new record replaces it, and the old one links to the new one. Records are short, one or two pages, numbered in order and stored with the code.
- **Sources:** S209 (2011-11-15), S210 (2026-03-24)
- **Evidence:** long-standing, consistent expert practice
- **Recheck by:** 2027-06-26

### AD2. Write down when to look at it again
- **Claim:** Note how confident the team is, and which change should trigger a new look.
- **Source:** S210 (2026-03-24)
- **Evidence:** expert advice. The fixed review date and the script are our addition.
- **Recheck by:** 2027-06-26

### AD3. Give the reviewer the records
- **Claim:** In a pilot, a model reviewer without the records found none of the 19 known constraints. With the records as text it found about 53% of the broken ones, and with short structured rules about 61%. Results changed a lot between two runs.
- **Source:** S207 (October 2026)
- **Evidence:** a small pilot with five tasks from one .NET project. The difference between text and structured rules was not shown to be significant.
- **What to do:** give the reviewer each record that applies, and rely on automatic rules where you can. DC3 has a larger study that points the same way.
- **Recheck by:** 2027-06-26

### AD4. Show the agent a few recent records when it drafts one
- **Claim:** Drafts written from the title alone were the furthest from the records people wrote, and much longer. Adding the last three to five records helped about as much as adding all of them.
- **Source:** S208 (2026)
- **Evidence:** more than 4,500 records from 750 open source projects. It measured similarity to the original text, not whether the decision was good.
- **Recheck by:** 2027-06-26

### AD5. Let the agent propose, not decide
- **Claim:** The agent reads the records before it edits, stops when a task conflicts with one, and proposes a replacement. It never overrides an accepted record silently.
- **Sources:** S206 (decision record page), S217 (2026-10-02)
- **Evidence:** practitioner advice. In S217, an agent followed an outdated record and built an extra layer around it instead of reporting the conflict. It fits SF3 and DC6.
- **What to do:** say in AGENTS.md that accepted records are binding, and that the agent must stop and report when one no longer fits.
- **Recheck by:** 2027-06-26

## Disputed

### AD6. Replace a record, or update it in place?

| | AD1, the usual practice | S217, Duncan Davidson |
| --- | --- | --- |
| When the decision changes | Write a new record and link the old one | Update the record, and let Git keep the history |
| Reason | The old reasoning stays easy to find | Agents read one short record that is true now |

- **Our reading:** keep AD1. A replaced record is easy to check by script, and a rewritten one is not. S217 is one person's experience. To keep old records from misleading agents, tell them that superseded ones are history only.
- **Recheck by:** 2027-06-30

## Gaps

- We tested the script in nine cases on Linux. It has not run on Windows, with a real agent, or in a pull request.
- No study was found that shows whether records improve the code that agents write.
- The `pilot` branch has a newer version as a [plugin](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/decision-records/README.md), with tests that ran on Windows. This page still shows the first version.
- Decisions that affect several repositories need one shared place. That is not settled here.
