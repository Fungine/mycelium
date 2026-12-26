# Unattended runs: CI, schedules and cloud agents

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Never combine untrusted text, secrets and outside access in one unattended agent (UR1).
- Instruction files in a pull request are an attack route (UR2).
- Schedule a task only after it works reliably by hand (UR3).

For running Droid in scripts, see [Claude Code and Droid](claude-code-and-droid.md#using-droid-in-scripts-and-ci).

## Current claims

### UR1. Keep untrusted input, secrets and outside access apart
- **Claim:** Microsoft showed that a planted instruction could make an agent in GitHub Actions reveal an API key. That case was fixed in Claude Code 2.1.128. The lasting advice is to allow at most two of these in one workflow: untrusted input, secrets or sensitive tools, and actions with outside effect.
- **Source:** S87 (2026-06-05)
- **Evidence:** security research on a confirmed vulnerability
- **Recheck by:** 2027-01-26

### UR2. Do not trust instruction files from outside contributors
- **Claim:** In tests of real workflows, every provider was open to at least one severe attack. AGENTS.md or CLAUDE.md files added in a pull request worked more often than text in its description. Limiting automatic review to known authors blocked all nine attacks through pull requests.
- **Source:** S88 (June 2026, revised 2026-11-02)
- **Evidence:** measured on live workflows, with few runs for each case. Some newer models resisted.
- **Recheck by:** 2027-01-26

### UR3. Make it reliable by hand before scheduling it
- **Claim:** Run a task manually until it is stable, then schedule it. Give each run a clear end, a limit and a short report.
- **Sources:** S8 (undated), S49 (2026-06-30)
- **Evidence:** vendor guidance
- **Recheck by:** 2027-03-26

### UR4. Unattended work needs stronger checks
- **Claim:** Nobody is there to correct a wrong assumption, so it can shape the whole run. Give the agent the missing facts first, and rely on enforced checks, not its own summary.
- **Source:** S7 (undated)
- **Evidence:** vendor guidance
- **Recheck by:** 2027-03-26

## Gaps

- Cloud agent products are not compared.
