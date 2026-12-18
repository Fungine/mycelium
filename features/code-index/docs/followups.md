# Follow-ups (from the final review triage, 2026-12-18)

## Decide before CI rollout
- **I4 SNAPSHOT/Nexus in CI (approval A7).** Each CI matrix leg builds on a fresh runner, so sibling SNAPSHOTs and internal Nexus can't resolve. Options are listed in `code-index/docs/rollout.md`: one ordered build job, publish SNAPSHOTs, or a shared `~/.m2`.

## Fix before Task 15 (real-repo pilot)
- Sanitize gate: expect fail-closed stops on real repos until step 5 strips annotation-member defaults, remaining plugin `<configuration>` values, Participant organization/organizationUrl/timezone, MailingList keys, MANIFEST/YAML/JSON values, and `name` on Plugin/Dependency if it holds free text.
- Endpoints: Feign/client interfaces with `@GetMapping` emit SERVES (no `@Controller` gating); class-level `@RequestMapping(method=)` is ignored.
- `declaredVersion` for `${…}`/dependencyManagement versions is unverified. Version-agnostic g:a matching is not proven with a mismatched version.
- Test links: `@SpringJUnitConfig`, `@SpringBootTest(classes=)`, `@Import` and `@ImportResource` are not recognised.
- `rollout.md:61` understates what `build-*` artifacts contain: raw `.properties`/XML are still in `classes/` (Maven copies resources there), and Angular ships `src/`. Read access to the tooling repo equals read access to indexed source and raw config.

## Fix before CI rollout
- Quadlet memory is hard-coded at 2G/4G, while compose uses `${HEAP}`/`${PAGECACHE}`. `VOLP` naming has no volume-exists guard.
- download-artifact v8 zero-match behaviour in index-load is unverified. Action SHA→tag pins are not re-verified. The actionlint download doesn't verify its binary checksum.
- The actions/cache store key is shared across matrix legs (load re-validates).
- build.sh strips only symlinks, so a FIFO/device under `target/classes` makes load.sh die (fail-fast).
- The Quadlet runtime branch (`INDEX_RUNTIME=quadlet`), the workflows and C1 (git-lfs) are untested on a real runner/VM.

## Acceptable for the pilot (recorded)
- swap.sh exit-7 paths are untested. The restore-failure path restarts the reader on unknown data.
- A failure mid-load leaves the writer up with a partial graph (the reader is unaffected; the next run resets).
- Commented-out Angular calls are extracted. Literal `'{id}'` paths are skipped (counted).
- IndexRun history doesn't accumulate across loads (scan.reset).
- Neo4j CE has no RBAC: anyone with READER_PASSWORD can change it (noted in mcp.md).
