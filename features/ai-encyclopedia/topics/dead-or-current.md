# Dead or current? A list of 14 claims, checked

Written 2026-12-26 from the sources in [sources.md](../sources.md). It checks a list from another AI assistant that called seven practices obsolete and seven current. "Partly" means the advice is useful but the stated reason or certainty is not supported.

## Summary

- Most of the advice is sensible. The flat wording is the problem: several items rest on vendor guidance or opinion, and three have evidence against the stated reason.
- **Instruction file length:** a controlled test found no loss of obedience between 25 and 500 lines (OB1).
- **MCP servers:** Claude Code and Droid now load tool definitions only when needed, so idle servers cost much less than the list says (OB2).
- **Short test output:** it is tidy, but the number of steps drives cost far more than the size of each output (OB3).
- **Two items need care on your machines:** `git reset --hard` deletes uncommitted work (OB7), and Claude Code has no sandbox on native Windows (OB6).

## Called obsolete

| Claim | Verdict | Why |
| --- | --- | --- |
| Instruction files over 500 lines | Partly | Short files are still the vendors' advice (C1), but obedience did not drop in the one direct test (OB1) |
| Role-play teams of manager, architect, coder and tester | Mostly supported | High failure rates and little gain over one agent (OB4). A separate checker can still help (AG4) |
| LangChain and AutoGPT for coding | Partly | The extra layer showed no gain in solved tasks (OB5). LangChain was still common for building other agents in 2025 |
| Ten or more MCP servers for local tools | Partly | Command-line tools are still simpler (TL1), but the idle cost is mostly gone (OB2) |
| Begging in the prompt instead of using tools | Supported by vendors | Use hooks and checks for hard rules (TL3, TL6) |
| One endless conversation | Mostly supported | Cost grows faster than the number of steps (OB3), and models weaken on long input (C6). Running out of space is now less of a problem (C7) |
| `git add -A` in unattended loops | Supported by our test | It staged a secrets file and a log when no ignore file listed them (OB7) |

## Called current best practice

| Claim | Verdict | Why |
| --- | --- | --- |
| Instruction file of 60 to 100 lines, with links to detail | Partly | Reasonable, but no test supports that exact range (C1, C4, OB1) |
| One line when tests pass, details when they fail | Partly | Works well with Maven (OB8). Lower cost is not proven (OB3, CM2) |
| Turn rules into linters, types and structure tests | Supported by vendors | See TL3, AR2 and FM1. We found no source for "after correcting the agent twice" |
| Sandbox first, then full freedom inside | Partly | Fewer prompts, but the sandbox has gaps (OB6, PL3) |
| Strong model plans, cheaper model builds, you review the result | Partly | Gains from splitting are small and measured on older models (PT5). We found no test of the full recipe |
| Give the agent the running application, logs and database | Supported by vendors | See VF3. We found no measured study of logs or database access |
| Limit rounds, time out commands, roll back cleanly | Mostly supported | Limits are standard advice (LP2), and missing timeouts lost runs in one study (OB5). The rollback command is risky (OB7) |

## Current claims

### OB1. File length did not change obedience in a direct test
- **Claim:** Claude Code followed a simple rule in 60.0% of cases with a 25-line file, 65.2% at 100 lines, 67.7% at 250 and 64.0% at 500. The differences were not significant. Another study found no significant change in solved tasks between 0 and 50 rules.
- **Sources:** S170 (about May 2026), S171 (revised 2026-05-28)
- **Evidence:** two measured studies. The first used one trivial rule in 1,650 single-prompt sessions, and the second used small Python bug fixes.
- **What to do:** keep files short to save cost and upkeep, and put hard rules in checks. Obedience of 60% to 68% is too low for a rule that matters.
- **Applies to:** Claude Code with Sonnet 4.6 and Opus 4.6. Files over 500 lines and long conversations were not tested.
- **Recheck by:** 2027-06-26

### OB2. Idle MCP servers now cost much less
- **Claim:** By default Claude Code loads only tool names and server instructions at the start. One test with 65 tools cut the first request from 27,184 to 9,722 tokens. Droid also delays loading MCP tools, and Factory reported an average saving of 15.1%, or 50.8% with more than 100 hidden tools.
- **Sources:** S167 (undated), S168 (2026-09-30), S169 (2026-05-20)
- **Evidence:** vendor documentation, one blogger's test with scripted model replies, and the vendor's own usage data
- **Exceptions:** Claude Code loads everything at the start on some setups, such as Microsoft Foundry on Azure. S168 also saw this with a custom API address.
- **What still holds:** every server adds security risk (SF4), and overlapping tools can confuse the agent (TL1).
- **Recheck by:** 2027-01-26

### OB3. Steps drive cost more than output size
- **Claim:** Across 600 recorded runs, the number of steps explained about 84% of the variation in cost. The average size of tool output explained about 4%. Cost grew faster than the number of steps.
- **Source:** S172 (2026)
- **Evidence:** measured on recorded runs with open models. It shows a link, not a cause.
- **What to do:** shorten output only if the agent can still see the failure. When cutting text, say what was removed and how to get it, so the agent does not repeat the command.
- **Recheck by:** 2027-06-26

### OB4. Role-play teams failed often
- **Claim:** Seven open source multi-agent systems, including ChatDev and MetaGPT, failed on 41% to 86.7% of tasks. Clearer roles and an added check raised ChatDev's success by 9.4% and 15.6%, but did not fix all problems.
- **Source:** S164 (March 2025, revised 2025-10-26)
- **Evidence:** measured study with older models such as GPT-4o. It cites earlier work for the comparison with one agent and did not run its own.
- **Recheck by:** 2027-06-26

### OB5. A heavier harness mostly adds cost, not solved tasks
- **Claim:** With the model held fixed, only 2 of 72 comparisons of Claude Code, Codex and the minimal tool Pi showed a detectable difference in success, and neither survived correction. The typical cost ratio was 1.33. In another study, an agent built on LangGraph solved about as many tasks as the vendors' own tools, but cost about 1.2 to 1.6 times as much per solved task.
- **Sources:** S165 (about December 2026), S166 (2026-09-08)
- **Evidence:** two measured studies. Droid was not in either. S166 lacks cost records for some Claude runs, so its cost range is uncertain.
- **Timeouts:** in S165, Pi lost some long runs to commands that hung, because it has no default timeout.
- **On "obsolete":** a study of open source agent projects counts LangChain and LangGraph among the ten most common frameworks (S176, data to July 2025). It covers agents in general, not coding. We did not check AutoGPT's current use.
- **Recheck by:** 2027-03-26

### OB6. A sandbox cuts prompts, but is not a licence for full freedom
- **Claim:** Anthropic reports 84% fewer permission prompts with sandboxing in its internal use. It says both file and network limits are needed, because either one alone can be bypassed.
- **Source:** S174 (2025-10-20, modified 2026-10-18)
- **Evidence:** the vendor's own figure. It counts prompts, not prevented incidents.
- **For your machines:** Claude Code's sandbox does not work on native Windows, and its documentation says it is not a security boundary (PL3). For unattended runs, use a container or virtual machine with no production credentials.
- **Recheck by:** 2027-01-26

### OB7. Stage named files, scan for secrets, and roll back only in a separate copy
- **Claim:** In our test, `git add -A` staged an unlisted `.env` file and a log. After both were listed in `.gitignore`, it skipped them. `git reset --hard` deleted uncommitted edits and left new untracked files in place, so it is not a clean rollback either.
- **Sources:** S178 (2026-12-26), S175 (2026-03-17)
- **Evidence:** our own test. S175 reports secrets in 3.2% of commits made with Claude Code, against 1.5% of all public commits. That comes from a vendor of secret scanners, and it does not show that `git add -A` was the cause.
- **What to do:** keep `.gitignore` complete, stage files by name, and run a secret scanner such as gitleaks before each commit. Let a loop reset only a worktree or clone that holds nobody else's work.
- **Recheck by:** 2027-06-26

### OB8. Quiet test output with Maven
- **Claim:** `mvn -B -q -Dmaven.test.redirectTestOutputToFile=true -DtrimStackTrace=true test` printed nothing when tests passed, against 43 lines normally. On failure it printed 19 lines instead of 70, including the test, line number, and expected and actual values.
- **Sources:** S178 (2026-12-26), S173 (2025-12-09)
- **Evidence:** our own test on a two-test project with Maven 3.9.11 and Surefire 3.5.2 on Linux. S173 is a practitioner's article that recommends the same idea.
- **Careful:** silence can also mean that no tests ran. Have the script check the exit code and print the number of tests. On Windows PowerShell, put quotes around each `-D` option.
- **Recheck by:** 2027-06-26

### OB9. Planning and context handling help small models and tight limits most
- **Claim:** Managing context was worth 35.7 points with a 32,000-token window, but only 2.7 points at 128,000. Planning added 11.6 points for a small model. For two larger ones it cut cost by about 30% while success fell by 2.0 and 0.4 points.
- **Source:** S177 (2026-09-17)
- **Evidence:** measured study of four open models, mainly on SWE-bench Verified. Claude and GPT models were not tested.
- **Recheck by:** 2027-06-26

## Gaps

- No test was found of instruction files longer than 500 lines, or of obedience to Java design rules.
- No independent test compared command-line tools with MCP now that both agents delay loading.
- The Maven command has not been run on Windows, on a Spring project or with several modules.
