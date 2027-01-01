# Windows and Linux: what differs for agents

Written 2026-12-26, updated 2027-01-01, from the sources in [sources.md](../sources.md). It covers Windows as the main platform and Bazzite, a Linux system with a read-only base.

## Summary

- Hooks are the main trap. The same command can run in Git Bash, PowerShell or cmd.exe, depending on the tool (PL1).
- Write hook logic once in a language that runs everywhere, not once for each shell (PL2).
- Claude Code has no sandbox on native Windows. Use WSL 2 if you need one (PL3).
- Fix line endings in the repository, or formatting checks may differ between machines (PL5).
- On Bazzite, install tools in your home folder or a container, and avoid changing the base system (PL6).

## Differences

| Topic | Windows | Bazzite |
| --- | --- | --- |
| Claude Code hooks run in | Git Bash if installed, otherwise PowerShell | sh |
| Droid project hooks run in | cmd.exe | Not checked, as Claude Code is planned there |
| Claude Code's shell tools | PowerShell, and Bash when Git Bash is installed | Bash |
| Claude Code sandbox | Only inside WSL 2 | Yes, with bubblewrap and socat installed |
| Droid sandbox | Yes, on Windows 11 hosts that support it | Yes, with bubblewrap |
| Maven wrapper | `mvnw.cmd` | `./mvnw` |

Sources: S106, S107, S118, S119, S120, S121, S125. The Maven row is general knowledge.

## Current claims

### PL1. Hook commands run in different shells
- **Claim:** On Windows, Claude Code uses Git Bash for hooks, or PowerShell when Git Bash is missing. Droid uses cmd.exe for user and project hooks, which cannot run .sh files and writes variables as %NAME%. Droid's plugin hooks can choose another shell.
- **Sources:** S118 (undated), S106 (undated)
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### PL2. Keep the logic in one portable script
- **Claim:** Factory advises packaging a cross-platform hook as a plugin that starts an interpreter such as Node directly, without a shell. Claude Code offers the same direct form, but on Windows it needs a real .exe, not a .cmd file.
- **Sources:** S106 (undated), S118 (undated)
- **Evidence:** vendor documentation
- **What to do:** use Python or Node, or a single-file Java program, since Java developers already have a JDK. Let the script choose `mvnw.cmd` or `./mvnw`. The Java option is our idea and is untested.
- **Recheck by:** 2027-01-26

### PL3. Sandboxing depends on the platform and the tool
- **Claim:** Claude Code's sandbox works on Linux and WSL 2, not on native Windows. It does not cover hooks or local MCP servers, and the documentation says it is not a security boundary. Droid's sandbox also works on supported Windows 11 machines and covers hooks and MCP servers. Both are off by default.
- **Sources:** S119 (undated), S120 (undated), S107 (2026-11-13 entry)
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### PL4. Block commands in both shells on Windows
- **Claim:** Claude Code has separate Bash and PowerShell tools. A hook that inspects commands must match both. A deny rule for Bash turns PowerShell off without a warning, unless PowerShell has its own rule or is switched on explicitly.
- **Source:** S121 (undated)
- **Watch out for:** from version 2.1.358, auto mode checks an unclear `rm` in Git Bash itself, where it used to ask or refuse (S221). Add a deny rule if you never want such deletions.
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### PL5. Set line endings in .gitattributes
- **Claim:** Spotless follows Git's line ending rules by default and strongly advises keeping that. A `.gitattributes` file sets them for everyone.
- **Source:** S69 (undated)
- **Evidence:** project documentation
- **What to do:** decide the rule before the first formatting run. For example, `* text=auto eol=lf`, with `*.cmd text eol=crlf` for Windows scripts. The second rule is our suggestion.
- **Recheck by:** 2027-06-26

### PL6. Leave Bazzite's base system alone
- **Claim:** Bazzite's documentation calls adding packages to the base system a last resort, because it can block updates. It prefers Flatpak, Homebrew or containers.
- **Sources:** S122 (undated), S123 (undated), S125 (undated)
- **Evidence:** project documentation
- **What to do:** Claude Code's own installer writes to the home folder and Homebrew is also supported, so neither should need the base system. We have not tested this on Bazzite.
- **Recheck by:** 2027-06-26

### PL7. Containers on Bazzite can hide tools from each other
- **Claim:** One user found that a browser in a Distrobox container could not reach a Claude Code installed with Homebrew on the host, until the Homebrew folder was shared with the container.
- **Source:** S124 (2026-01-20)
- **Evidence:** one practitioner's report
- **What to do:** keep the agent, the JDK and Maven in the same place, either all on the host or all in one container.
- **Recheck by:** 2027-06-26

## What the later scripts should handle

1. Start the same portable script from each tool's own hook settings.
2. Accept the tool names of both agents (CD5).
3. Pick the right Maven wrapper for the platform.
4. Stop after a fixed number of rounds (CD3).
5. Print a short reason when a check fails, so the agent can fix it (DC2).

## Gaps

- Nothing here was tested on Windows or Bazzite.
- We did not confirm whether bubblewrap and socat are already present on Bazzite. Claude Code's `/sandbox` panel lists what is missing.
