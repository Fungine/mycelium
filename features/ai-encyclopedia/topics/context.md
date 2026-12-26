# Context: instruction files, memory and long sessions

Pilot topic page. Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Keep always-loaded instructions short, and include only what the agent cannot learn from the repository (C1, C2).
- Do not expect an instruction file to make the agent more successful. The largest test found no significant gain and higher cost (C3, disputed on cost).
- Put occasional procedures in skills or linked files that load when needed (C4).
- Start a new conversation for each separate task, or after repeated failed corrections (C5).
- Running out of room matters less than it did. A focused context still helps quality and cost (C6, C7).

## Current claims

### C1. Keep the always-loaded instruction file short
- **Claim:** Every line in AGENTS.md or CLAUDE.md takes attention on every task. OpenAI's team uses about 100 lines as a map to other files. Claude Code's docs recommend staying under 200.
- **Sources:** S4 (2026-02-11), S7 (undated), S8 (undated)
- **Evidence:** vendor guidance and vendor experience. One direct test found no loss of obedience up to 500 lines (OB1).
- **Recheck by:** 2027-03-26

### C2. Write down only what the agent cannot find itself
- **Claim:** Useful content is exact test and build commands, misleading spots in the code, team decisions and repeated corrections. Descriptions of the file layout do not help.
- **Sources:** S7 (undated), S5 (2026-01-09), S9 (revised 2026-09-29)
- **Evidence:** vendor guidance; the point about repository overviews is also measured in S9
- **Applies to:** S9 tested Python repositories only
- **Recheck by:** 2027-03-26

### C4. Load detail only when it is needed
- **Claim:** Keep a small entry point and let the agent open linked files, skills or search results as required. The trade-off is that looking things up at run time is slower than having them ready.
- **Sources:** S6 (2025-09-29), S4 (2026-02-11), S7 (undated), S5 (2026-01-09)
- **Evidence:** vendor guidance, consistent across three vendors. TL2 has measured support for small skills.
- **Recheck by:** 2027-03-26

### C5. Use one conversation per unit of work
- **Claim:** Stay in a conversation while iterating on the same problem. Start fresh for a different task, or when the agent repeats mistakes. Claude Code's docs suggest clearing after two failed corrections and writing a better prompt.
- **Sources:** S5 (2026-01-09), S7 (undated), S8 (undated)
- **Evidence:** vendor guidance, consistent across three vendors
- **Recheck by:** 2027-03-26

### C6. Models get less reliable as input grows
- **Claim:** In tests of 18 models, performance fell as input length increased, even on simple tasks.
- **Source:** S11 (2025-07-14)
- **Evidence:** measured study by Chroma, which sells search products
- **Applies to:** 2025 and earlier models, such as Claude Opus 4, GPT-4.1 and Gemini 2.5 Pro. The tasks were synthetic, not coding. Whether the size of the effect holds for current models has not been checked.
- **Recheck by:** 2027-01-26, because the models are old

### C8. Keep notes outside the conversation for long work
- **Claim:** For work that outlasts one context window, have the agent save progress and next steps to files that a later session can read. Summarising the conversation in place (compaction) is the other main method.
- **Sources:** S6 (2025-09-29), S1 (2026-03-24, modified 2026-10-18)
- **Evidence:** vendor experience
- **Recheck by:** 2027-03-26

### C11. Do not assume a memory tool will help
- **Claim:** In tests of four memory systems, 11 of 12 combinations did no better than having no memory. Irrelevant memories lowered results for three of the models tested. Checked notes from earlier work gave small gains that were not statistically clear.
- **Source:** S92 (2026-09-20)
- **Evidence:** measured on 111 coding tasks
- **Applies to:** models other than Claude and GPT. Memory built into coding tools was not tested.
- **Recheck by:** 2027-03-26

### C9. Use subagents for isolation, not for better answers
- **Claim:** Subagents suit parallel work, noisy output and independent review. They cost extra tokens, and handing over the same task does not improve the answer.
- **Sources:** S7 (undated), S8 (undated)
- **Evidence:** vendor guidance
- **Applies to:** the second sentence is Claude Code guidance only
- **Recheck by:** 2027-01-26

## Disputed

### C3. Do instruction files make agents better or cheaper?

| | S9, Gloaguen et al. | S10, Lulla et al. |
| --- | --- | --- |
| Published | 2026-02-12, revised 2026-09-29 | 2026-01-28, revised 2026-03-30 |
| Tested | Four agent and model pairs, on SWE-bench and a new benchmark | One agent (Codex, gpt-5.2-codex), 124 small pull requests |
| Task success | No significant change | Not tested for correctness |
| Cost or speed | Cost up by more than 20% on average | Median run time down 28.64%, median output tokens down 16.58% |

- **Our reading:** S9 carries more weight on usefulness, because it measured whether tasks were solved. S10 shows runs can be faster, but not that the results were right. The two measured different things, so they do not fully contradict each other.
- **Detail:** In S9, files written by developers did significantly better than files generated by a model.
- **Recheck by:** 2027-06-26

## Outdated

### C7. "The context window is your main constraint, so manage it aggressively"
- **Replaced by:** Most current Claude models have a 1M-token window and compact automatically, so running out is rare. Clearing between tasks is still worthwhile.
- **Source:** S7 (undated, copy read 2026-12-26)
- **Applies to:** Claude Code

### C10. "Long runs need full context resets"
- **Replaced by:** Resets were needed with Sonnet 4.5, which tended to wrap up early. The author dropped them with Opus 4.5.
- **Source:** S1 (2026-03-24, modified 2026-10-18)
- **Applies to:** one team's setup. The wider lesson is to recheck workarounds whenever the model changes.

## Gaps

- No independent study here covers one conversation per task (C5) or notes for long work (C8).
- No test of the memory features built into coding tools was found.
