# Claude Code and Factory's Droid side by side

Written 2026-12-26 from the sources in [sources.md](../sources.md). Both change weekly, so recheck this page often. For operating system differences, see [Windows and Linux](windows-and-linux.md).

## Summary

- The practices in this knowledge base apply to both. The file names and some limits differ.
- Keep project rules in one AGENTS.md, which both read (CD1).
- Package shared skills, reviewers and hooks once, as a Claude Code plugin. Droid can install that format (CD2).
- Both can refuse to stop until your checks pass, but Droid sets no limit on how often (CD3).
- Factory reports that Droid scores higher on one benchmark. We found no independent confirmation (CD7).

## Where things are

| Purpose | Claude Code | Droid |
| --- | --- | --- |
| Project rules | CLAUDE.md, or AGENTS.md when there is no CLAUDE.md | AGENTS.md; also reads CLAUDE.md |
| Skills | `.claude/skills/` | `.factory/skills/` or `.agents/skills/` |
| Reviewer and helper agents | `.claude/agents/` | `.factory/droids/`, with an import for Claude Code agents |
| Hooks | `.claude/settings.json` | `.factory/hooks.json` |
| MCP servers | `.mcp.json` | `.factory/mcp.json` |
| Plan before editing | Plan mode | Spec Mode, with an optional separate model |
| Work until done | `/goal`, or a Stop hook | A Stop hook, or a loop that repeats when Droid stops |
| Repeat on a timer | `/loop` | `/loop` |
| Large parallel work | Subagents | Workstreams, which replace Missions |
| Review of local changes | `/code-review` | `/review` |
| Run from a script | `claude -p` | `droid exec` |
| Models | Claude models | Models from several vendors |

Sources: S48, S103, S104, S106, S107, S108, S110, S113, S114, S118, S126, S127, S128. Claude Code's skill, agent and MCP paths and its plan mode and review command come from its own documentation (S7).

## The design loop on both

The [design loop](design-checks.md) needs four parts:

| Part | Claude Code | Droid |
| --- | --- | --- |
| Exact checks after each round | Stop hook that runs the build | The same script in a Stop hook |
| Fresh design reviewer | Subagent that can only read | Custom droid with `tools: read-only` |
| End condition | `/goal` with a turn limit | The Stop hook, with your own counter |
| Protected design files | Hook or deny rule on those paths | Hook on those paths, plus a sandbox write rule |

This is our design from the documentation. It has not been run in either tool.

## Current claims

### CD1. One AGENTS.md can serve both
- **Claim:** Droid reads AGENTS.md and CLAUDE.md. Claude Code 2.1.277 and later reads AGENTS.md when the project has no CLAUDE.md. If you need a CLAUDE.md, import AGENTS.md in it.
- **Sources:** S103 (undated), S114 (undated)
- **Evidence:** vendor documentation
- **What to do:** do not repeat rules in both files, because Droid reads both.
- **Recheck by:** 2027-01-26

### CD2. A Claude Code plugin can carry shared parts to Droid
- **Claim:** Droid installs plugins in Claude Code's layout and converts agents and MCP settings. The skills documentation does not list `.claude/skills` as a place Droid looks, so loose skills there may be missed.
- **Sources:** S104 (undated), S105 (undated)
- **Evidence:** vendor documentation, not tested here
- **Recheck by:** 2027-01-26

### CD3. Stop hooks need your own limit in Droid
- **Claim:** In both tools, a Stop hook can send the agent back to work. Claude Code overrides it after eight blocks in a row without a tool call. Droid sets no such limit.
- **Sources:** S106 (undated), S115 (undated)
- **Evidence:** vendor documentation
- **What to do:** count the rounds in the script and stop at a maximum. Both tools tell the script when it has already sent the agent back.
- **Recheck by:** 2027-01-26

### CD4. Droid has no documented match for /goal
- **Claim:** Droid 1.27.0 added loops that repeat each time it stops, up to a limit. The command reference still describes timed loops only, and we found no second model that judges a condition.
- **Sources:** S107 (2026-12-03 entry), S108 (undated)
- **Evidence:** vendor changelog and documentation
- **Recheck by:** 2027-01-26

### CD5. Hook scripts need small changes to work in both
- **Claim:** The settings format and events are close, but tool names differ: Bash is Execute in Droid, and Write is Create. Droid accepts Claude Code's names in matchers, but the script always receives Droid's names. Droid can also edit through ApplyPatch, which must be matched separately.
- **Source:** S106 (undated)
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### CD6. Start with workstreams, not Missions
- **Claim:** Factory is retiring Missions in favour of workstreams, where a lead agent splits a goal among several agents. Guides that recommend Missions are going out of date.
- **Sources:** S109 (undated), S110 (undated)
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### CD7. The published comparison comes from Factory
- **Claim:** With Claude Opus 5.5 on Terminal-Bench 4, Factory measured a 65.2% pass rate for Droid and 57.6% for Claude Code.
- **Sources:** S111 (2026-10-29), S112 (updated 2026-11-30)
- **Evidence:** vendor test with three trials for each task. S112 notes that it was not independently verified, and its author sells a related product.
- **What to do:** compare both on a few of your own tasks, as [measuring your setup](measuring-your-setup.md) describes.
- **Recheck by:** 2027-01-26

### CD8. Check what session data leaves the company
- **Claim:** Since Droid 1.16.0, only Enterprise plans can turn off the syncing of session contents to Factory.
- **Source:** S107 (2026-11-20 entry)
- **Evidence:** vendor changelog
- **What to do:** confirm your plan and settings before using Droid on private code. We have not compared this with Claude Code's data handling.
- **Recheck by:** 2027-01-26

## Using Droid in scripts and CI

- `droid exec` only reads by default. `--auto low` allows file edits, and `medium` adds builds, commits and pushes (S113).
- Exit code 0 means the run finished, not that the task succeeded. Run your own checks afterwards (S113).
- Droid's automatic pull request review reads your rules from `.factory/skills/review-guidelines/SKILL.md`. On GitHub and GitLab it uses the target branch's copy, so a pull request cannot change the rules it is reviewed against (S116).

## Skill packs

Superpowers, Compound Engineering and OpenSpec document support for Droid. We found no mention of Droid in the files we checked for Ponytail, BMAD Method and gstack. Ponytail does offer a plain AGENTS.md for other agents. Spec Kit was not confirmed.

Sources: S117, S53

## Gaps

- Neither tool was run for this page.
- We found no documented Java language server plugin for Droid. An MCP server such as Serena is a possible route.
- Prices and plans are not compared.
