# Agentic programming knowledge base

**Start here.** This page lists the best practices and the obsolete ones. Each line links to the topic with the details, sources and dates. State of the field as of 2027-01-01.

[Best practices](#best-practices) · [Obsolete practices](#obsolete-practices) · [Called obsolete, but not proven](#called-obsolete-but-not-proven) · [Still disputed](#still-disputed) · [All topics](#all-topics)

**Agents covered:** Claude Code and Factory's Droid, on Windows and Linux. See [the two side by side](topics/claude-code-and-droid.md).

**Tool policy:** free and open source tools are recommended first, with their licences. Paid options are marked. The policy covers the tools around the agent, not the agent or model.

## Where things stand

Agents now handle long tasks well when the result can be checked automatically ([ST2](topics/current-state.md#st2-agents-do-best-where-results-can-be-checked-automatically)). They are weaker on judgement, and very large projects still mostly fail ([ST3](topics/current-state.md#st3-very-long-software-projects-mostly-fail)). They clearly produce more code, but far less of that gain reaches releases ([EV1](topics/evidence.md#ev1-more-code-does-not-mean-as-many-more-releases)). How much time they save one developer is still unknown ([EV2](topics/evidence.md#ev2-individual-time-savings-are-not-reliably-measured)).

## Best practices

"Support" shows what the advice rests on:

- **Measured:** at least one study or test with numbers backs the main point.
- **Advice:** guidance or experience from vendors and practitioners, or tool documentation.
- **Our test:** we tried it ourselves, on a small scale.

### Giving the agent work

| Do this | Support | Details |
| --- | --- | --- |
| Say what the agent cannot see: the goal, limits and what "done" means | Advice | [WF1](topics/workflows.md#wf1-say-what-the-agent-cannot-see), [KP1](topics/karpathy.md#kp1-give-success-criteria-instead-of-instructions) |
| Write a plan for larger work, and skip it for small fixes | Advice | [WF2](topics/workflows.md#wf2-plan-larger-work-in-writing-and-skip-the-plan-for-small-fixes) |
| Read the plan before you approve it | Measured, small trial | [WF7](topics/workflows.md#wf7-read-the-plan-before-you-approve-it) |
| Let the agent ask when details are missing | Measured | [WF8](topics/workflows.md#wf8-missing-details-cost-success-so-let-the-agent-ask) |
| Have the agent gather context before it edits | Measured | [WF3](topics/workflows.md#wf3-gather-context-before-editing-and-validate-after), [FL1](topics/failure-patterns.md#fl1-failures-start-early-usually-from-misused-information) |
| Keep changes small, and review them yourself before sharing | Advice | [WF4](topics/workflows.md#wf4-keep-pull-requests-small-and-review-them-before-sharing), [TP2](topics/team-practice.md#tp2-a-person-stays-responsible-for-every-change) |
| Set review depth by risk, not by size | Advice | [TP5](topics/team-practice.md#tp5-set-review-depth-by-risk-not-by-size) |

### Instructions and context

| Do this | Support | Details |
| --- | --- | --- |
| Keep the instruction file short, and link to details | Advice | [C1](topics/context.md#c1-keep-the-always-loaded-instruction-file-short), [C4](topics/context.md#c4-load-detail-only-when-it-is-needed) |
| Write down only what the agent cannot find by itself | Advice | [C2](topics/context.md#c2-write-down-only-what-the-agent-cannot-find-itself) |
| Update documentation in the same change, and remove what is wrong | Measured in part | [TP4](topics/team-practice.md#tp4-update-documentation-in-the-same-change-and-remove-what-is-wrong) |
| Share one AGENTS.md between Claude Code and Droid | Advice | [CD1](topics/claude-code-and-droid.md#cd1-one-agentsmd-can-serve-both) |
| Use one conversation per task, and restart after repeated failures | Advice | [C5](topics/context.md#c5-use-one-conversation-per-unit-of-work), [FL2](topics/failure-patterns.md#fl2-agents-rarely-recover-by-themselves) |
| Keep progress notes in files for long work | Advice | [C8](topics/context.md#c8-keep-notes-outside-the-conversation-for-long-work), [PT2](topics/loop-patterns.md#pt2-keep-the-task-list-in-json-and-let-the-agent-change-only-one-field) |

### Checking the result

| Do this | Support | Details |
| --- | --- | --- |
| Give the agent a check it can run | Measured | [VF1](topics/verification.md#vf1-give-the-agent-a-check-it-can-run) |
| For bug fixes and new rules, follow the [red/green flow](topics/red-green.md): one failing test, then the code | Measured in part, order disputed | [RG2](topics/red-green.md#rg2-a-test-that-never-failed-proves-nothing), [RG5](topics/red-green.md#rg5-getting-the-test-right-is-the-hard-part) |
| Freeze tests while the agent makes them pass | Measured | [RG3](topics/red-green.md#rg3-freeze-the-tests-and-offer-an-honest-way-out) |
| Ask for the command and its output, not a statement | Measured | [VF2](topics/verification.md#vf2-ask-for-evidence-not-a-statement), [FL3](topics/failure-patterns.md#fl3-reported-success-may-be-false) |
| Run the feature as well as the tests | Advice | [VF3](topics/verification.md#vf3-run-the-feature-not-only-the-tests) |
| Protect tests and rules, because agents sometimes weaken them | Measured | [VF5](topics/verification.md#vf5-assume-the-check-can-be-gamed), [DC6](topics/design-checks.md#dc6-protect-the-rules-from-the-agent), [FL7](topics/failure-patterns.md#fl7-asking-the-agent-not-to-cheat-barely-helps) |
| Read the tests the agent writes, especially mocks | Measured in part | [VF8](topics/verification.md#vf8-read-the-tests-the-agent-writes) |
| Use a fresh reviewer, and treat its comments as suggestions | Advice | [VF4](topics/verification.md#vf4-use-a-reviewer-that-has-not-seen-the-work-being-done), [VF7](topics/verification.md#vf7-treat-ai-review-comments-as-suggestions) |

### Design and formatting

| Do this | Support | Details |
| --- | --- | --- |
| Check the agreed design as well as the tests | Advice | [DC1](topics/design-checks.md#dc1-passing-tests-are-not-proof-that-the-design-was-followed), [DC2](topics/design-checks.md#dc2-run-exact-checks-first-and-model-reviews-second) |
| Record important decisions, let only a person accept them, and look at them again | Advice | [Decision records](topics/decision-records.md), [AD1](topics/decision-records.md#ad1-keep-old-records-and-replace-instead-of-rewriting), [AD2](topics/decision-records.md#ad2-write-down-when-to-look-at-it-again) |
| Run architecture rules as tests | Measured, few cases | [AR2](topics/architecture-and-ddd.md#ar2-make-architecture-rules-run-as-tests) |
| In old code, freeze existing violations and block new ones | Advice | [AR3](topics/architecture-and-ddd.md#ar3-in-legacy-code-freeze-old-violations-and-block-new-ones) |
| Leave formatting to a tool, and format only changed files | Advice | [FM1](topics/code-formatting.md#fm1-leave-formatting-to-a-tool), [FM3](topics/code-formatting.md#fm3-format-only-what-changed) |
| Record current behaviour in tests before changing legacy code | Advice | [LC3](topics/legacy-code.md#lc3-record-current-behaviour-before-changing-it) |
| Compare old and new code on the same inputs when replacing legacy parts | Advice | [LC6](topics/legacy-code.md#lc6-compare-old-and-new-code-on-the-same-real-inputs) |

### Loops and unattended runs

| Do this | Support | Details |
| --- | --- | --- |
| Give every loop a measurable end and a limit | Advice | [LP2](topics/agent-loops.md#lp2-write-a-measurable-stop-condition-with-a-limit) |
| Use loops for work that can be checked, not for judgement | Measured in part | [LP3](topics/agent-loops.md#lp3-use-loops-for-checkable-work-not-for-judgement), [ST2](topics/current-state.md#st2-agents-do-best-where-results-can-be-checked-automatically) |
| Try a loop on a small slice, and by hand, before scheduling it | Advice | [LP5](topics/agent-loops.md#lp5-try-a-loop-on-a-small-slice-first), [UR3](topics/unattended-runs.md#ur3-make-it-reliable-by-hand-before-scheduling-it) |
| Test copied loop scripts before trusting them | Our test | [PT7](topics/loop-patterns.md#pt7-test-copied-loop-scripts-before-trusting-them) |
| Stage files by name, scan for secrets, and roll back only in a separate copy | Our test | [OB7](topics/dead-or-current.md#ob7-stage-named-files-scan-for-secrets-and-roll-back-only-in-a-separate-copy) |

### Safety

| Do this | Support | Details |
| --- | --- | --- |
| Put unbreakable rules in hooks or permissions | Advice | [TL3](topics/tools-and-extensions.md#tl3-put-unbreakable-rules-in-hooks-or-permissions) |
| Assume prompt injection can succeed, and limit access | Measured | [SF1](topics/safety.md#sf1-assume-prompt-injection-can-succeed), [SF2](topics/safety.md#sf2-limit-access-first) |
| Use a sandbox, and know its gaps on Windows | Advice | [OB6](topics/dead-or-current.md#ob6-a-sandbox-cuts-prompts-but-is-not-a-licence-for-full-freedom), [PL3](topics/windows-and-linux.md#pl3-sandboxing-depends-on-the-platform-and-the-tool) |
| Read skills and MCP servers before installing them | Measured for skills | [SF5](topics/safety.md#sf5-read-a-skill-before-installing-it), [SF4](topics/safety.md#sf4-vet-mcp-servers-and-check-them-again-when-they-change) |
| Check every new dependency, and wait before taking new versions | Measured in part | [SF7](topics/safety.md#sf7-check-every-new-dependency) |
| Keep untrusted input, secrets and outside access apart | Advice | [UR1](topics/unattended-runs.md#ur1-keep-untrusted-input-secrets-and-outside-access-apart) |

### Tools, agents and cost

| Do this | Support | Details |
| --- | --- | --- |
| Prefer command-line tools, and connect only the servers you need | Advice | [TL1](topics/tools-and-extensions.md#tl1-connect-only-the-tools-you-need) |
| Use small, curated skills | Measured | [TL2](topics/tools-and-extensions.md#tl2-small-curated-skills-improve-results) |
| Use several agents only when the work splits cleanly | Measured | [AG1](topics/several-agents.md#ag1-match-the-number-of-agents-to-the-shape-of-the-task), [AG3](topics/several-agents.md#ag3-do-not-split-connected-features-between-agents) |
| Give parallel agents separate working copies | Advice | [AG5](topics/several-agents.md#ag5-give-parallel-agents-separate-working-copies), [PT4](topics/loop-patterns.md#pt4-worktrees-separate-files-not-everything) |
| In Java, find callers through the compiled classes and a text search | Our test | [IX12](topics/code-indexing.md#ix12-in-java-the-compiled-classes-know-every-caller) |
| In web and mobile code, use Graphify, and index related repositories together, with a workspace file | Our test | [IX13](topics/code-indexing.md#ix13-in-typescript-graphify-is-almost-never-wrong-but-misses-users), [IX14](topics/code-indexing.md#ix14-how-much-graphify-sees-of-a-web-or-mobile-app-depends-on-the-framework) |
| Cut wasted steps first when you want to lower cost | Measured link, not a proven cause | [OB3](topics/dead-or-current.md#ob3-steps-drive-cost-more-than-output-size) |
| Test a new rule, skill or tool on your own tasks before keeping it | Advice | [ME1](topics/measuring-your-setup.md#me1-test-before-adding-a-rule-skill-or-tool), [ME3](topics/measuring-your-setup.md#me3-compare-with-and-without-more-than-once) |

## Obsolete practices

| Stop doing this | Do this instead | Details |
| --- | --- | --- |
| Managing the context window aggressively | Let the tool compact it, and clear between tasks | [C7](topics/context.md#c7-the-context-window-is-your-main-constraint-so-manage-it-aggressively) |
| Forcing full context resets in long runs | Keep notes in files, and recheck old workarounds when the model changes | [C10](topics/context.md#c10-long-runs-need-full-context-resets) |
| Writing rules in capitals or with "IMPORTANT" | Use plain wording, and hooks for hard rules | [TL6](topics/tools-and-extensions.md#tl6-capitals-and-important-make-the-agent-obey) |
| Following MCP guides built on sessions | Follow the 2026-07-28 specification | [TL7](topics/tools-and-extensions.md#tl7-mcp-setup-guides-built-on-sessions) |
| Choosing tools by SWE-bench Pro scores | Test on your own tasks | [ST6](topics/current-state.md#st6-use-swe-bench-pro-instead-of-swe-bench-verified), [ME1](topics/measuring-your-setup.md#me1-test-before-adding-a-rule-skill-or-tool) |
| Assuming agents need custom tools instead of plain Bash | Test both with your model | [PT9](topics/loop-patterns.md#pt9-custom-file-and-search-tools-beat-plain-bash) |
| Building role-play teams of manager, architect, coder and tester | Use one agent, with a separate checker for hard work | [OB4](topics/dead-or-current.md#ob4-role-play-teams-failed-often), [AG4](topics/several-agents.md#ag4-separate-the-builder-from-the-checker-when-a-task-is-at-the-edge-of-ability) |
| Starting new work with Droid's Missions | Use workstreams | [CD6](topics/claude-code-and-droid.md#cd6-start-with-workstreams-not-missions) |
| Quoting "AI makes developers 19% slower" as current | Say that the effect is not reliably measured | [EV6](topics/evidence.md#ev6-ai-makes-experienced-developers-19-slower), [EV2](topics/evidence.md#ev2-individual-time-savings-are-not-reliably-measured) |

## Called obsolete, but not proven

These are often declared dead. The evidence does not go that far.

| Claim | What we found | Details |
| --- | --- | --- |
| Long instruction files make the agent disobey | No loss was found between 25 and 500 lines. Short files are still easier to maintain | [OB1](topics/dead-or-current.md#ob1-file-length-did-not-change-obedience-in-a-direct-test) |
| Many MCP servers fill the context | Both agents now load tools only when needed. Security risk remains | [OB2](topics/dead-or-current.md#ob2-idle-mcp-servers-now-cost-much-less), [SF4](topics/safety.md#sf4-vet-mcp-servers-and-check-them-again-when-they-change) |
| Shorter tool output saves money | Results are mixed, and one setup cost more | [CM2](topics/cost-and-models.md#cm2-tools-that-shrink-output-may-not-save-money), [OB3](topics/dead-or-current.md#ob3-steps-drive-cost-more-than-output-size) |
| Agent frameworks such as LangChain are dead | They showed no gain for coding, but were still common for building other agents in 2025 | [OB5](topics/dead-or-current.md#ob5-a-heavier-harness-mostly-adds-cost-not-solved-tasks) |

The full check of 14 such claims is in [Dead or current?](topics/dead-or-current.md).

## Still disputed

| Question | Details |
| --- | --- |
| Do instruction files make agents better or cheaper? | [C3](topics/context.md#c3-do-instruction-files-make-agents-better-or-cheaper) |
| Should the agent write tests first? | [WF5](topics/workflows.md#wf5-should-the-agent-write-tests-first) |
| Do agents lower code quality? | [EV4](topics/evidence.md#ev4-do-agents-lower-code-quality) |
| How much does Ponytail save? | [SP3](topics/skill-packs.md#sp3-how-much-does-ponytail-save) |
| When a decision changes, replace its record or update it? | [AD6](topics/decision-records.md#ad6-replace-a-record-or-update-it-in-place) |

## All topics

| Page | Covers | Claim IDs |
| --- | --- | --- |
| [Current state](topics/current-state.md) | Tools, models and limits | ST |
| [Claude Code and Droid](topics/claude-code-and-droid.md) | Where each feature lives, and what differs | CD |
| [Windows and Linux](topics/windows-and-linux.md) | Hooks, shells, sandboxes and line endings, including Bazzite | PL |
| [Workflows](topics/workflows.md) | Explore, plan, implement, review | WF |
| [Agent loops](topics/agent-loops.md) | Goals, timed loops, Ralph loop | LP |
| [Loop patterns](topics/loop-patterns.md) | Six building blocks, a corrected script and common faults | PT |
| [Dead or current?](topics/dead-or-current.md) | 14 common claims about obsolete and current practice, checked | OB |
| [Articles checked](topics/article-reviews.md) | Suggested articles, compared point by point | None |
| [AI Pattern Book](topics/ai-pattern-book.md) | How it compares, and how far to trust it | None |
| [Design checks in the loop](topics/design-checks.md) | Stopping only when the agreed design is met | DC |
| [Karpathy's practices](topics/karpathy.md) | What Andrej Karpathy recommends, and what is wrongly credited | KP |
| [Context](topics/context.md) | Instruction files, memory, long sessions | C |
| [Tools and extensions](topics/tools-and-extensions.md) | MCP, skills, hooks | TL |
| [Skill packs](topics/skill-packs.md) | Superpowers, Ponytail and others | SP |
| [Several agents](topics/several-agents.md) | Subagents and parallel work | AG |
| [Verification](topics/verification.md) | Tests, review, evaluation | VF |
| [Red/green flow](topics/red-green.md) | Step-by-step flow with a check script for Maven | RG |
| [Decision records](topics/decision-records.md) | When to write an ADR, who accepts it, how to check and revisit it | AD |
| [Architecture and DDD](topics/architecture-and-ddd.md) | Validating domain-driven design and boundaries in Java | AR |
| [Code formatting](topics/code-formatting.md) | Applying an existing formatter configuration | FM |
| [Code indexing](topics/code-indexing.md) | Search, language servers, compiled classes and code graphs | IX |
| [Code index design](topics/code-index-design.md) | An index for many repositories, replaced for Java | IX |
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
