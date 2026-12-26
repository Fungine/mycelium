# Andrej Karpathy's practices for coding agents

Written 2026-12-26 from the sources in [sources.md](../sources.md). Wherever possible, this page uses Karpathy's own posts, talks and code instead of articles about them.

## Summary

- Give the agent a goal it can check, not a list of steps (KP1).
- Work in small steps, and make checking fast. Checking is the bottleneck (KP2).
- Review closely. The typical mistakes are wrong assumptions and overcomplicated code (KP3).
- Own the spec and the understanding, even when the agent writes the code (KP4).
- For anything you can measure, let an agent try, measure, and keep or discard in a loop (KP5).
- Several popular "Karpathy" rules and numbers are not his (see the table at the end).

Karpathy's advice is one expert's experience, not a controlled study. It changed quickly too: Karpathy went from about 20% agent coding in November 2025 to about 80% in December (S133).

## Two different things called "the Karpathy loop"

| | Generate and verify | Autoresearch |
| --- | --- | --- |
| From | A talk in June 2025 | A repository from March 2026 |
| Who checks | A person | A fixed measurement |
| Each round | The agent proposes a small change, and you check it | The agent changes one file, measures, then keeps or reverts |
| Speed comes from | Making review quick and easy | Short experiments of equal length |
| Best for | Features, design work, anything needing judgement | Performance and other work with one clear number |

One of the two articles that started this page (S140, S148) uses the first meaning. Many other articles use the second. Karpathy did not coin the term "loop engineering", as that article also says (S140).

Sources: S134, S135, S140

## Autoresearch step by step

1. **Baseline:** measure the unchanged code first.
2. **Change:** the agent edits the one file it is allowed to touch, and commits.
3. **Measure:** a script the agent must not change runs for a fixed time and gives one number.
4. **Decide:** if the number improves, keep the commit. If not, go back to the last good one.
5. **Record:** log every attempt, including failures and crashes.
6. **Repeat.**

A small gain that adds ugly code is not worth keeping. Equal results with less code are (S135).

### What to change before using it on company code

| Original | Our advice | Why |
| --- | --- | --- |
| "Never stop" until a person interrupts | Set a limit on rounds, time or cost | LP2 |
| Run with all permissions disabled | Use a sandbox and limited permissions | SF1, SF2 |
| Do not edit the measuring script, by instruction only | Block edits with a hook or deny rule | DC6, TL3 |
| One number decides | The number, plus tests and design checks | DC1 |
| Any improvement counts | Repeat the measurement and ignore gains within the noise | S137 |

For Java, a possible first use is one slow method with a JMH benchmark, on its own branch, with the tests as a second gate. This is our suggestion and has not been tried.

## Current claims

### KP1. Give success criteria instead of instructions
- **Claim:** Agents are very good at looping until they meet a specific goal. Karpathy suggests having the agent write tests first and then pass them, or write a simple correct version first and then optimise it without breaking correctness.
- **Source:** S133 (2026-01-26)
- **Evidence:** practitioner experience. Whether tests must come first is disputed (WF5).
- **Recheck by:** 2027-03-26

### KP2. Keep the agent on a short leash and make checking fast
- **Claim:** Ask for one small, concrete change at a time, and review it before the next. A very large diff does not help if a person still has to check it. Give the agent more freedom step by step, only as far as you can verify the result.
- **Sources:** S134 (2025-06-17), S138 (2025-04-25)
- **Evidence:** practitioner experience from 2025, before the large improvement in agents at the end of that year. By 2026 Karpathy gave agents far more freedom, but still watched code that mattered (KP3).
- **Recheck by:** 2027-03-26

### KP3. Watch for wrong assumptions and bloat
- **Claim:** Agents make subtle conceptual mistakes. They assume without asking, rarely push back, overcomplicate code, leave dead code behind, and change things unrelated to the task. Instructions in CLAUDE.md did not fully fix this.
- **Sources:** S133 (2026-01-26), S136 (spring 2026 talk)
- **Evidence:** practitioner experience, consistent with FL1, FL5 and SP2
- **What to do:** ask for assumptions before the work, then ask whether a simpler solution exists.
- **Recheck by:** 2027-03-26

### KP4. Own the spec, the judgement and the understanding
- **Claim:** Karpathy separates vibe coding, which lets anyone build something, from agentic engineering, which keeps professional quality. People stay responsible for the spec, the design and the oversight. Karpathy prefers working out a detailed spec with the agent over a tool's plan mode.
- **Source:** S136 (spring 2026 talk)
- **Evidence:** expert opinion
- **Example:** one of Karpathy's agents matched payments to accounts by email address instead of a permanent user ID. The code ran, but the design was wrong. This is what [design checks](design-checks.md) are for.
- **Recheck by:** 2027-03-26

### KP5. Automate what you can measure
- **Claim:** If a result cannot be evaluated, it cannot be left to an autoresearch loop. Karpathy's agent reportedly ran about 700 experiments in two days and found about 20 improvements, cutting one training time by 11%.
- **Sources:** S135 (March 2026), S139 (March 2026), S141 (March 2026)
- **Evidence:** the method comes from the repository. The quote and the results come from secondary summaries, because we could not open the original posts.
- **Recheck by:** 2027-03-26

### KP6. The loop also works on ordinary software, with care
- **Claim:** Shopify's chief executive used the same loop on the Liquid template engine. About 120 experiments cut parse and render time by 53% in the author's own benchmark. The measuring script also ran the tests, so a broken change could not count as a gain.
- **Sources:** S142 (2026-03-13), S137 (2026-03-15)
- **Evidence:** a single case. When S137 was written, the change was not merged and the project's own test runs were failing. We did not check what happened later.
- **Watch out for:** an agent can improve the number without improving the software, and small gains may be measurement noise.
- **Recheck by:** 2027-03-26

### KP7. Let an agent maintain a wiki, with sources kept separate
- **Claim:** Instead of searching raw documents each time, let the agent build linked Markdown pages from them. Keep three layers: sources it never edits, the wiki it maintains, and a file with the rules. Check it regularly for contradictions, outdated claims and missing links.
- **Source:** S143 (2026-04-04)
- **Evidence:** practitioner proposal, reported to work at about 100 sources and hundreds of pages
- **For this encyclopedia:** it already follows most of this pattern. We log sources and check links and dates, but we do not store copies of the sources or keep a change log beyond Git.
- **Recheck by:** 2027-06-26

### KP8. Write documentation that agents can use
- **Claim:** Most documentation still tells a person where to click. Provide text and commands that can be handed to an agent.
- **Sources:** S134 (2025-06-17), S136 (spring 2026 talk)
- **Evidence:** expert opinion
- **Recheck by:** 2027-06-26

### KP9. Expect your own coding skill to fade
- **Claim:** Karpathy noticed a slow loss of the ability to write code by hand, and notes that reading code is a separate skill.
- **Source:** S133 (2026-01-26)
- **Evidence:** one person's experience. TP1 describes the same risk for teams.
- **Recheck by:** 2027-06-26

## Often credited to Karpathy, but not theirs

| Claim | What we found |
| --- | --- |
| "Karpathy's CLAUDE.md" with four rules | Written by Jiayuan Zhang, based on Karpathy's January post (S144). The rules are think first, keep it simple, change only what is needed, and work towards a checkable goal. They are sensible, but the repository contains no measurements (S145). |
| Those rules cut mistakes from 41% to 11% | We found no method, sample or baseline. The article that repeats it gives none (S146). Do not quote this number. |
| Karpathy's "agents.md framework" | The same site says elsewhere that Karpathy has not published one (S147). |

## Gaps

- We could not open some posts on X directly. S133's text was read from a search copy and a mirror.
- Exact dates of the 2026 talk and interview were not confirmed.
- No controlled study of these practices as a set was found.
