---
name: decision-record
description: Propose an architecture decision record (ADR) and check the records before a merge. Use when a decision is hard to undo or affects other modules or repositories, and before merging a branch in a repository that has docs/adr.
---

# Decision records

A record says what was decided, why, and what follows from it. You may propose one. Only a person accepts it.

## When to propose one

Propose one when a decision is hard to undo, or affects other modules or repositories. Most changes need none.

## Propose

1. Read the records in `docs/adr`. If your task conflicts with an accepted one, say so to the user.
2. Copy [template.md](template.md) to `docs/adr/NNNN-short-title.md`. `NNNN` is the next free number, with four digits.
3. Replace every value. They are examples. Keep `status: proposed`. Leave `decision-makers` empty: the person who accepts the record fills it in.
4. Never set `status: accepted`.
5. Stop and ask the user to decide.

Never rewrite or delete an accepted record. If the decision changes, propose a new record.

## Check before a merge

In the repository that holds the record, run:

```
git fetch
python "${CLAUDE_PLUGIN_ROOT}/scripts/adrcheck.py"
```

On Linux, use `python3`. If the path above still shows a variable, put `${DROID_PLUGIN_ROOT}` in its place. The script compares with `origin/main`. A local `main` that is behind lacks the records accepted since, so a rewrite of them would pass. If the repository has no remote, or you merge into another branch, name that branch at the end, for example `main`.

Exit code 0 means no problems. Exit code 1 means a problem, or that the script can't tell. Report what it prints. An open proposal is a problem until a person has decided, so don't change the record to make the check pass.
