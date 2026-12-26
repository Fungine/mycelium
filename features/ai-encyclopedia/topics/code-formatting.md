# Code formatting: following an existing configuration

Written 2026-12-26 from the sources in [sources.md](../sources.md). The examples are for Java.

## Summary

- Let a formatter apply the rules. Do not ask the agent to remember indents or import order (FM1).
- Spotless is the best fit for a Maven build, and it can use an exported Eclipse or IntelliJ configuration (FM2).
- Format only changed files in legacy code (FM3).
- Run the formatter automatically after edits, and check again in CI (FM4).

## Which tool for which configuration

| You have | Use | Watch out for |
| --- | --- | --- |
| Eclipse formatter XML | Spotless with its Eclipse step | Set the Eclipse version so everyone gets the same result |
| Eclipse configuration, but the team uses IntelliJ | Spotless with the Eclipse file as the only authority | See the section below |
| Eclipse import order file | Spotless importOrder | Add the steps for unused and wildcard imports separately |
| IntelliJ code style XML | IntelliJ's command-line formatter, directly or through Spotless | Slow in Spotless, which starts the IDE for each file. The command cannot run while another IntelliJ is open. |
| IntelliJ already open | IntelliJ's MCP server, with reformat_file | Works only on the developer's machine, not in CI |

Sources: S69 to S71

## Current claims

### FM1. Leave formatting to a tool
- **Claim:** Cursor advises against copying style guides into agent rules, because a linter does it better. A formatter gives the same result every time and uses no model tokens.
- **Sources:** S5 (2026-01-09), S69 (undated)
- **Evidence:** vendor guidance; the second sentence is our reasoning
- **Recheck by:** 2027-06-26

### FM2. Spotless can use the configuration you already have
- **Claim:** It accepts an Eclipse formatter file, an import order given as a list or file, and an IntelliJ code style file. It can also remove unused imports and reject wildcard imports.
- **Source:** S69 (undated)
- **Evidence:** project documentation
- **Recheck by:** 2027-06-26

### FM3. Format only what changed
- **Claim:** Spotless's ratchetFrom setting limits formatting to files changed since a branch such as origin/main. This avoids a huge formatting change in old code.
- **Source:** S69 (undated)
- **Evidence:** project documentation
- **Applies to:** whole files, so touching one line can still reformat the rest of that file
- **Recheck by:** 2027-06-26

### FM4. Run it after every edit, and check it in CI
- **Claim:** A hook in Claude Code or Droid can format each file after an edit, whether or not the agent remembers. IntelliJ's formatter also has a dry-run mode that fails when a file would change.
- **Sources:** S7 (undated), S106 (undated), S70 (undated)
- **Evidence:** vendor documentation. The CI check is our recommendation, because hooks do not cover people or other tools.
- **Recheck by:** 2027-01-26

### FM5. IntelliJ can import an Eclipse profile, but let the build decide
- **Claim:** IntelliJ imports Eclipse XML profiles directly. A separate plugin, Adapter for Eclipse Code Formatter, runs Eclipse's own formatter inside IntelliJ.
- **Sources:** S97 (undated), S98 (undated)
- **Evidence:** vendor documentation and the plugin listing, which did not show us its latest version
- **Recheck by:** 2027-03-26

## Eclipse configuration with IntelliJ

This is our recommendation for a team in this position:

1. **Keep the Eclipse files in the repository** as the only source of the rules.
2. **Let Spotless apply them** for people, agents and CI. The result then does not depend on the IDE.
3. **Set up IntelliJ to come close.** Import the Eclipse profile, or try the adapter plugin. IntelliJ uses its own formatter after an import, so expect small differences.
4. **Do not use IntelliJ's reformat_file tool** for agents here. It could undo what Spotless produces.
5. **Start with changed files only** (FM3).
6. **Fix line endings in .gitattributes** if people work on both Windows and Linux (PL5).

## Suggested Maven setup

A starting point based on the Spotless documentation. It has not been run on a real repository.

```xml
<plugin>
  <groupId>com.diffplug.spotless</groupId>
  <artifactId>spotless-maven-plugin</artifactId>
  <version>${spotless.version}</version>
  <configuration>
    <ratchetFrom>origin/main</ratchetFrom>
    <java>
      <eclipse>
        <file>${project.basedir}/eclipse-formatter.xml</file>
      </eclipse>
      <importOrder>
        <file>${project.basedir}/eclipse.importorder</file>
      </importOrder>
      <removeUnusedImports/>
      <forbidWildcardImports/>
    </java>
  </configuration>
</plugin>
```

The agent runs `mvn spotless:apply` after editing. CI runs `mvn spotless:check`.

## Gaps

- We have not checked whether the adapter plugin supports your IntelliJ version.
- We have not compared the output of Spotless's Eclipse and IntelliJ steps on the same code.
