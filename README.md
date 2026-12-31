# mycelium

A toolkit for coding agents that work on large Java, Maven and Spring code: how to understand it and change it safely.

## Features

| Feature | What it does |
|---|---|
| [`features/sample-repos`](features/sample-repos/README.md) | Made-up Maven repositories with planted problems, to test the tools on. |
| [`features/decision-records`](features/decision-records/README.md) | A plugin: agents propose decision records, and a script checks them before a merge. |
| [`features/code-index`](features/code-index/README.md) | A plugin: asks who uses a class, across repositories, before an agent changes it. |
| [`features/ai-encyclopedia`](features/ai-encyclopedia/README.md) | Dated, sourced notes on programming with agents: workflows, checks, tools, safety and cost. |

## Install

**One skill, after a review:** copy its folder. [`features/code-index`](features/code-index/README.md#install-it) shows how, and says what a security review should know.

**A whole plugin:** clone this repository, and name its folder. In Claude Code:

```
claude plugin marketplace add <path to this folder>
claude plugin install code-index@mycelium
```

In Factory's Droid. These commands come from its documentation, they aren't tried yet:

```
droid plugin marketplace add <path to this folder>
droid plugin install code-index@mycelium
```

The README of a plugin says what it needs, and how to use it.
