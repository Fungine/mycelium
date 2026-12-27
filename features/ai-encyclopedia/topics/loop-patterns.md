# Loop patterns: six building blocks, checked

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md). It checks a list of patterns and scripts that came from another AI assistant against the original sources.

## Summary

- All six patterns are real and useful, but several of the scripts that came with them have faults (PT7).
- Most of the ideas come down to three rules: start fresh, keep state in files, and let exact checks decide.
- The Ralph loop's creator advises against using it on existing code (PT1). For legacy Java, use small tasks with design checks instead.
- The four papers and guides are good background, but some of their results are old (PT8, PT9).

## The six patterns

| Pattern | What it is | Use it for | More |
| --- | --- | --- | --- |
| Outer loop | A script restarts the agent with an empty context each round | A list of small, checkable tasks | PT1, LP4 |
| Memory in files | A task list and a progress log that each new round reads | Work longer than one conversation | PT2, C8 |
| Backpressure | Fast, exact checks that reject bad work | Every loop | PT3, DC2 |
| Metric ratchet | Keep a change only if one number improves | Performance work | [Karpathy](karpathy.md), KP5 |
| Worktrees | A separate working copy for each agent | Independent tasks in parallel | PT4, AG5 |
| Architect and editor | A strong model plans, a cheaper one edits | Lower cost on larger changes | PT5 |

## A corrected outer loop

This version runs on Windows and Linux with Python. Unlike the original, it does not believe the agent. It stops only when the build passes and every task is marked done.

```python
import json, os, subprocess, sys
from pathlib import Path

MAX_ROUNDS = 10
AGENT = ["claude", "-p"]            # for Droid: ["droid", "exec", "--auto", "low"]
MAVEN = str(Path("mvnw.cmd" if os.name == "nt" else "mvnw").resolve())
PROMPT = ("Read tasks.json and progress.txt. Do ONE task whose passes is false. "
          "Run the build. Set passes to true only if it succeeds. "
          "Add what you learned to progress.txt.")

def finished():
    tasks = json.loads(Path("tasks.json").read_text(encoding="utf-8"))
    return bool(tasks) and all(t["passes"] is True for t in tasks)

for number in range(1, MAX_ROUNDS + 1):
    print(f"Round {number} of {MAX_ROUNDS}", flush=True)
    try:
        subprocess.run([*AGENT, PROMPT], timeout=1800)
    except subprocess.TimeoutExpired:
        print("The agent took too long, starting a new round")
    build = subprocess.run([MAVEN, "verify"])
    if build.returncode == 0 and finished():
        sys.exit(0)
sys.exit("Stopped at the round limit. Work is unfinished.")
```

`tasks.json` is a list such as `[{"task": "Add validation to orders", "passes": false}]`.

We tested the loop's logic on Linux with a stand-in for the agent and the build. It stopped correctly when all tasks were done. It did not stop early for a failing build, an empty task list or an agent that only claimed to be finished. It has not been run with a real agent, or on Windows.

Before real use:

- **Permissions:** allow only editing and the build command in the agent's settings. Do not use the option that skips all permissions, unless the agent runs in an isolated container or virtual machine.
- **Droid:** `--auto low` allows edits, but builds may need `medium`, which also allows commits and pushes (S113).
- **Design:** passing tests are not enough. Put architecture rules in the Maven build and add a separate design review (DC1).
- **Task list:** the agent marks its own tasks as done, so check the list yourself at the end.

## Current claims

### PT1. The Ralph loop was meant for new projects
- **Claim:** Geoffrey Huntley describes it as a loop that feeds the same prompt to an agent, with one task per round. Huntley would not use it in an existing code base, and expects about 90% of a new project to get done.
- **Source:** S149 (2025-07-14)
- **Evidence:** the creator's own experience
- **What to do:** on existing code, keep the fresh context and the task list, but give it small tasks and stronger checks.
- **Recheck by:** 2027-03-26

### PT2. Keep the task list in JSON and let the agent change only one field
- **Claim:** Anthropic used a list of features that all start as failing, one feature per session, a progress file and Git history. JSON was chosen because the model was less likely to rewrite it than Markdown. Agents marked work as done too early until they had to test it like a user.
- **Source:** S150 (2025-11-26)
- **Evidence:** one vendor team's experience, without numbers
- **Recheck by:** 2027-01-26

### PT3. Make one fast command the gate
- **Claim:** Huntley calls quick rejection of bad work "backpressure". Armin Ronacher puts the important commands in one place, and wants them to be fast, quiet and clear about errors. Thoughtworks rated checks inside the coding session "Trial", meaning worth pursuing.
- **Sources:** S149 (2025-07-14), S151 (2025-06-12), S152 (2026-04-15)
- **Evidence:** consistent practitioner opinion
- **For Java:** Maven already gives you one command, so a Makefile adds little and needs extra tools on Windows. Run a quick check after each edit and the full `mvnw verify` before stopping.
- **Recheck by:** 2027-03-26

### PT4. Worktrees separate files, not everything
- **Claim:** Claude Code and Droid can both create a worktree with `--worktree`. Files that Git ignores, such as local settings, are not copied by default. Claude Code can copy them if you list them in `.worktreeinclude`.
- **Setup and cleanup:** a new worktree has no installed dependencies or running services. Factory's app can run a setup script after creating one and a cleanup script before removing it. In Claude Code, run the setup yourself or ask the agent to. We found no such scripts documented for the Droid command line.
- **Sources:** S153 (undated), S108 (undated), S188 (undated)
- **Evidence:** vendor documentation
- **Correction:** the list cites Simon Willison for worktrees. In that article, Willison had not adopted them and used fresh checkouts instead (S154, 2025-10-05).
- **Watch out for:** ports, databases and the local Maven repository are still shared. This point is our advice.
- **Recheck by:** 2027-01-26

### PT5. Splitting planning from editing gives small gains
- **Claim:** In aider's 2024 test, a pair of models passed 85% of tasks, against 79.7% for the best model alone. In a later study, separate viewing and editing helpers raised success from 69.9% to 72% and cut cost by 17.9%. A helper for editing alone raised cost.
- **Sources:** S155 (2024-09-26), S156 (about April 2026)
- **Evidence:** a tool maker's benchmark and a measured study, both with older models
- **For your tools:** Droid has a separate model setting for planning, and Claude Code can use a different model for each subagent. The aider command with o3 is out of date.
- **Recheck by:** 2027-01-26

### PT6. Start simple, and add structure only when it helps
- **Claim:** Anthropic describes five workflows: chaining, routing, parallel work, a lead with workers, and a maker with a checker. The advice is to add complexity only when it clearly improves results.
- **Source:** S157 (2024-12-19)
- **Evidence:** vendor guidance. A note on the page says much of the tooling it describes has changed.
- **For our design loop:** it is the maker and checker pattern, with exact checks first.
- **Recheck by:** 2027-03-26

### PT7. Test copied loop scripts before trusting them
- **Claim:** We ran the pasted outer loop and ratchet scripts with a stand-in agent and found the faults below.
- **Source:** S158 (2026-12-26)
- **Evidence:** our own test on Linux
- **Recheck by:** 2027-06-26

| Script | Fault | Effect |
| --- | --- | --- |
| Outer loop | It looks for the finish marker in the progress file, but the agent is told to print it | It ran all 20 rounds although the agent had finished |
| Outer loop | Any mention of the marker in that file counts | It stopped after one round without any work done |
| Ratchet | New files are never committed | A kept improvement can be missing the files it needs |
| Ratchet | New files stay after a revert | A rejected attempt leaks into the next one |
| Ratchet | A crash gives no score | It reverted, but only because the comparison failed with an error |
| Ratchet | It resets all tracked files | It would also delete your own uncommitted work (OB7) |
| Both | Bash only, and the outer loop skips all permissions | Not suited to Windows or to company code |

The published Ralph script checks the agent's output for the marker, so it does not have the first fault. It still trusts the agent's word, and skips permissions (S159).

### PT8. Reflection between attempts helps when there is real feedback
- **Claim:** In Reflexion, an agent writes down what went wrong and uses it in the next attempt. It reached 91% on a small coding benchmark, against 80% for GPT-4 alone. ReAct is the basic cycle of thinking, acting and observing that coding agents still use.
- **Sources:** S160 (2023-03-20, revised 2023-10-10), S161 (2022-10-06, revised 2023-03-10)
- **Evidence:** measured studies on models that have since been replaced. The link to today's agents is our reading.
- **Correction:** the abstract describes a memory buffer. It does not say that the notes are saved to disk.
- **Recheck by:** 2027-06-26

## Outdated

### PT9. "Custom file and search tools beat plain Bash"
- **Replaced by:** test it with your own model. SWE-agent showed in 2024 that a purpose-built interface helped. The same project's newer mini version uses only Bash and reports over 74% on SWE-bench Verified, against 12.5% on SWE-bench for the original.
- **Sources:** S162 (2024-05-06, revised 2024-11-11), S163 (undated)
- **Watch out for:** the two scores use different models and test sets, so they do not compare the tools fairly. They show that plain Bash can be enough. ST6 covers problems with SWE-bench scores.

## Gaps

- No controlled test of the outer loop on existing Java code was found.
- The corrected ratchet script is not written yet. [Karpathy's page](karpathy.md) lists what it needs.
