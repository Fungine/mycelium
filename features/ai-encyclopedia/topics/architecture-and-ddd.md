# Architecture validation and domain-driven design

Written 2026-12-26 from the sources in [sources.md](../sources.md). The examples are for Java.

## Summary

- Tools can check the structure of a domain-driven design. They cannot tell whether the model or its boundaries are right (AR1).
- Put the rules in the build as tests, so the agent gets a pass or fail (AR2).
- For a large legacy codebase, freeze today's violations and block new ones (AR3).
- To make these rules part of an agent's stop condition, see [design checks in the loop](design-checks.md).
- MCP is useful for showing the agent the architecture. The build should do the enforcing (AR6).

## Tools

| Tool | What it checks | Needs | Reached by the agent through | Licence |
| --- | --- | --- | --- | --- |
| ArchUnit | Any rule on packages, classes, layers and cycles, including onion architecture | Test code only | The normal test command | Apache 2.0 |
| jMolecules with ArchUnit | Rules between aggregates, entities, value objects and repositories | Annotations or interfaces in the code | The normal test command | Apache 2.0 |
| Spring Modulith | Module cycles, access to internals, allowed dependencies, and jMolecules rules if present | A Spring application arranged in modules | The normal test command | Apache 2.0 |
| jQAssistant with its jMolecules plugin | Types in several bounded contexts, mutable value objects, value objects that point to entities, forbidden dependencies between contexts | Annotations, and a graph scan | The build, or a query on the graph | GPL 3.0 |
| Context Mapper with ArchUnit | Whether annotated code matches a written domain model | A model in Context Mapper's language | The normal test command | Apache 2.0 |
| SonarQube architecture (paid) | Actual against intended dependencies | SonarQube Cloud, with a paid plan for the agent tools | SonarQube's MCP server | Commercial; source-available MCP server |

The free tools cover the checks we recommend. Licences are explained in [tools and licences](tools-and-licences.md).

Sources: S58 to S65 and S99

## Current claims

### AR1. Tools check the form of a domain model, not its meaning
- **Claim:** They can find a mutable value object or a dependency between the wrong contexts. Whether a boundary fits the business still needs people who know the domain.
- **Sources:** S62 (undated), S58 (undated)
- **Evidence:** the checks come from tool documentation; the limit is our conclusion from what those checks cover
- **Recheck by:** 2027-06-26

### AR2. Make architecture rules run as tests
- **Claim:** In one experiment, agents broke a visible architecture rule in 6 of 96 tickets without guidance. With written rules, tests or both, they broke none. Tests did not add measurable token cost.
- **Source:** S66 (2026-12-06)
- **Evidence:** pre-registered experiment, but run by the maintainers of the tool tested. It rests on only 6 events, so tests were not shown to beat written rules.
- **Applies to:** TypeScript projects, not Java
- **Recheck by:** 2027-03-26

### AR3. In legacy code, freeze old violations and block new ones
- **Claim:** ArchUnit's FreezingArchRule records current violations and reports only new ones. Fixed violations leave the list. The list can be kept in version control, and the build can be stopped from changing it.
- **Source:** S59 (version 1.5.1)
- **Evidence:** tool documentation
- **Recheck by:** 2027-06-26

### AR4. jMolecules makes design roles visible to tools and agents
- **Claim:** It marks classes as aggregate roots, entities, value objects and so on. ArchUnit, jQAssistant and Spring Modulith can then check them. The code must be annotated first.
- **Sources:** S58 (undated), S61 (version 2.1)
- **Evidence:** project documentation
- **Recheck by:** 2027-06-26

### AR5. More structural requirements make agents fail more often
- **Claim:** Pass rates fell by 27 points on average when backend tasks added a layered architecture, database and data mapping requirements. Database errors were the main cause.
- **Source:** S67 (2026-05-07, revised 2026-09-18)
- **Evidence:** measured study
- **Applies to:** Python and Node tasks. The effect of architecture alone was not separated here.
- **Recheck by:** 2027-06-26

### AR6. Use MCP to inform and the build to enforce
- **Claim:** SonarQube, a paid option, shows the pattern. Its MCP tools return the actual and the intended architecture, so an agent can check a dependency before writing it. An agent may ignore this, and the violation then appears only at the next analysis.
- **What to do:** for a free version, keep the architecture rules in the repository where the agent can read them, and enforce them with ArchUnit.
- **Sources:** S64 (2026-05-07), S65 (2026-10-30)
- **Evidence:** vendor documentation. In May the agent feature was in open beta for Team and Enterprise cloud plans.
- **Recheck by:** 2027-01-26

### AR7. The Context Mapper MCP server validates models, not code
- **Claim:** It creates and checks domain models written in Context Mapper's language. To compare code with that model, use the ArchUnit extension or the jQAssistant plugin.
- **Sources:** S68 (undated), S60 (2026-10-23), S63 (undated)
- **Evidence:** project documentation
- **Recheck by:** 2027-03-26

## How this fits mycelium

We have [measured jQAssistant](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/code-index/docs/measurements.md) on code split into modules. A suggested order, not yet tested:

1. **Write package-based ArchUnit rules** for the main boundaries, and freeze existing violations (AR3). This needs no annotations. In Spring applications already arranged in modules, Spring Modulith adds ready-made checks for boundaries and cycles.
2. **Annotate one bounded context** with jMolecules and add its rules (AR4).
3. **Try jQAssistant's jMolecules plugin** for checks across repositories, which ArchUnit tests in a single repository do not cover.

Check the plugin before planning around step 3. Its documentation names version 2.1.0, but the newest one we found on Maven Central was 2.1.0-M4 from April 2024. We measured jQAssistant 2.9.1, and have not tested them together.

## Gaps

- No dedicated MCP server that validates Java code against domain-driven design was found.
- No study of agents following domain-driven design in Java was found.
