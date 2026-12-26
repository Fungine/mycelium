# Agentic programming knowledge base

State of the field as of 2026-12-26. Every statement below points to a claim with its sources, dates and recheck date.

**Agents covered:** Claude Code and Factory's Droid, on Windows and Linux. See [the two side by side](topics/claude-code-and-droid.md).

**Tool policy:** free and open source tools are recommended first, with their licences. Paid options are marked. The policy covers the tools around the agent, not the agent or model.

## Where things stand

Agents now handle long tasks well when the result can be checked automatically (ST2). They are weaker on judgement, and very large projects still mostly fail (ST3). They clearly produce more code, but far less of that gain reaches releases (EV1). How much time they save one developer is still unknown (EV2).

## Practices that hold up best

1. **Give the agent a check it can run**, and ask to see the output (VF1, VF2).
2. **Say what it cannot see:** the goal, limits and team decisions (WF1).
3. **Keep standing instructions short**, and load the rest when needed (C1, C2, C4).
4. **Use one conversation per task**, and restart after repeated failed corrections (C5, FL2).
5. **Put unbreakable rules in hooks or permissions**, not in text (TL3).
6. **Assume prompt injection can succeed**, and limit access (SF1, SF2).
7. **Use several agents only when work splits cleanly** (AG1, AG3).
8. **Give every loop a measurable end and a limit** (LP2).
9. **Keep changes small and review them yourself** (WF4).
10. **Check the design as well as the tests** before a loop may stop (DC1, DC2).
11. **Let tools enforce formatting and architecture**, and block only new violations in old code (FM1, FM3, AR2, AR3).

Items 1, 6 and 7 have measured support. The others rest mainly on vendor or practitioner guidance.

## Still disputed

- Whether instruction files help (C3)
- Whether agents should write tests first (WF5)
- Whether agents lower code quality (EV4)
- How much Ponytail saves (SP3)

## Advice to stop following

- Managing the context window aggressively (C7), and forcing full context resets (C10)
- Writing rules in capitals (TL6)
- Following MCP guides built on sessions (TL7)
- Choosing tools by SWE-bench Pro scores (ST6)
- Assuming agents need custom tools instead of plain Bash (PT9)
- Quoting "AI makes developers 19% slower" as current (EV6)

See [Dead or current?](topics/dead-or-current.md) for more practices that are often called obsolete, and which of those claims hold.

## Pages

| Page | Covers | Claim IDs |
| --- | --- | --- |
| [Current state](topics/current-state.md) | Tools, models and limits | ST |
| [Claude Code and Droid](topics/claude-code-and-droid.md) | Where each feature lives, and what differs | CD |
| [Windows and Linux](topics/windows-and-linux.md) | Hooks, shells, sandboxes and line endings, including Bazzite | PL |
| [Workflows](topics/workflows.md) | Explore, plan, implement, review | WF |
| [Agent loops](topics/agent-loops.md) | Goals, timed loops, Ralph loop | LP |
| [Loop patterns](topics/loop-patterns.md) | Six building blocks, a corrected script and common faults | PT |
| [Dead or current?](topics/dead-or-current.md) | 14 common claims about obsolete and current practice, checked | OB |
| [Design checks in the loop](topics/design-checks.md) | Stopping only when the agreed design is met | DC |
| [Karpathy's practices](topics/karpathy.md) | What Andrej Karpathy recommends, and what is wrongly credited | KP |
| [Context](topics/context.md) | Instruction files, memory, long sessions | C |
| [Tools and extensions](topics/tools-and-extensions.md) | MCP, skills, hooks | TL |
| [Skill packs](topics/skill-packs.md) | Superpowers, Ponytail and others | SP |
| [Several agents](topics/several-agents.md) | Subagents and parallel work | AG |
| [Verification](topics/verification.md) | Tests, review, evaluation | VF |
| [Architecture and DDD](topics/architecture-and-ddd.md) | Validating domain-driven design and boundaries in Java | AR |
| [Code formatting](topics/code-formatting.md) | Applying an existing formatter configuration | FM |
| [Code indexing](topics/code-indexing.md) | Search, language servers and code graphs | IX |
| [Code index design](topics/code-index-design.md) | Proposed local and shared index for many repositories | IX |
| [Tools and licences](topics/tools-and-licences.md) | Free and open source tools, and what to use instead of paid ones | OS |
| [Safety](topics/safety.md) | Permissions, sandboxing, prompt injection | SF |
| [Unattended runs](topics/unattended-runs.md) | CI, schedules, cloud agents | UR |
| [Legacy code](topics/legacy-code.md) | Java upgrades and migrations | LC |
| [Cost and models](topics/cost-and-models.md) | What drives cost, choosing a model | CM |
| [Team practice](topics/team-practice.md) | Ownership, understanding, team rules | TP |
| [Measuring your setup](topics/measuring-your-setup.md) | Testing rules, skills and tools yourself | ME |
| [Evidence](topics/evidence.md) | Productivity, quality, cost | EV |
| [Failure patterns](topics/failure-patterns.md) | How agents go wrong | FL |
| [Source log](sources.md) | All sources with dates | S |

## Limits

- Not covered yet: licensing of generated code, comparisons of cloud agents and prices, user interface work, and building your own agents with an SDK.
- Some older pages still take their examples from Claude Code. The [comparison page](topics/claude-code-and-droid.md) gives Droid's equivalents. This knowledge base was also written by Claude, an Anthropic model.
- Many studies tested models that have since been replaced. Check "Applies to" before relying on a number.
- Most sources were read through extracted summaries. The source log marks partial reads and older copies.
