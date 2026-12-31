# Decision records

Decisions that are hard to undo get lost in chats and commit histories. Later, an agent or a person changes the code against them, because nobody can see what was decided and why. A decision record is a short file in the repository that keeps this. An agent may propose a record, but only a person may accept it.

## What works today

This folder is a plugin. It has:

- the skill [`decision-record`](skills/decision-record/SKILL.md): when to propose a record, and how, with a [template](skills/decision-record/template.md)
- the script [`adrcheck.py`](scripts/adrcheck.py), which checks the records before a merge

Run the script in the repository that holds the records. Use `python3` on Linux.

```
git fetch
python <path to this folder>/scripts/adrcheck.py
```

It compares with `origin/main`. A local `main` that is behind lacks the records accepted since, so a rewrite of them would pass. If the repository has no remote, or the branch is merged into another branch, name that branch at the end, for example `main`.

It reports open proposals, rewritten or deleted records, numbers used twice, missing fields, a `review-by` that isn't a date like `2027-06-30`, and links to records that don't exist. It lists reviews that are due, but doesn't fail because of them. Exit code 0 means no problems. Exit code 1 means a problem, or "can't tell".

It needs Python 3.11.5 or newer, and Git.

## Limits

- Only files named like `docs/adr/0007-short-title.md` are checked. A proposal under any other name isn't noticed.
- The script can't tell who accepted a record. Protect `docs/adr` with a required review.
- It only reads `review-by`. A person judges `revisit-when`.
- A record that was changed directly on the branch you compare with isn't noticed.
- A record that was proposed and accepted on the same branch is new for the script. If somebody rewrites it before the merge, only the review of the branch shows it.
