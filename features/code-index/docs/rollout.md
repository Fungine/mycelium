# Rollout (GitHub Actions + Quadlet)

Authored and statically validated only (`actionlint`, `quadlet -dryrun`). Nothing here has run on a runner or the team VM.
**Do not point these workflows at the real repo list before A5 (team VM, runner, backed-up storage) and A6 (internal network, no egress) in `approvals.md` are granted, and P7 (self-hosted runner) exists.**

## Pieces

**Dormant by design.** The workflows live in `features/code-index/.github/`, where GitHub does not run them (it only runs the repo-root `.github/workflows/`). To activate them, move `features/code-index/.github/workflows/*` and `actionlint.yaml` to the repo root `.github/`. Their paths already assume `features/code-index/`. Never activate them on a **public** repo: they use self-hosted runners and a clone token.

| File | Role |
|---|---|
| `.github/workflows/index-build.yml` | Nightly + dispatch (`repos-file` input, default `index-repos.yml`). One matrix job per repo runs `build.sh --only`. Exit 3 (missing) is a `::warning::`, artifact still uploaded. Only secret: `INDEX_REPO_TOKEN` (read-only clone token). No Neo4j secrets. |
| `.github/workflows/index-load.yml` | After a successful `index-build`: on `[self-hosted, index-host]`, downloads that run's artifacts (untrusted, `load.sh` validates), writes `podman/.env` from `WRITER_PASSWORD`/`READER_PASSWORD` (mode 600, removed afterwards), runs `load.sh` then `swap.sh`. |
| `.github/workflows/lint.yml` | `actionlint` (hosted) on every push/PR touching `.github/`. The bats suite runs only on `[self-hosted, podman, fixture-ci]`, for same-repo PRs and dispatch: the suite swaps fixture data into the reader, so it must never share a host with `index-host`. |
| `podman/quadlet/*` | Quadlet twins of `podman/compose.yaml` (reader, writer, volumes). |

`index-load` uses the repos file the build run used (artifact `index-repos`) and `applications.yml` from the default branch (`APPS_FILE` in the workflow). Both must exist in `features/code-index/` before enabling; the schedule is a no-op while `index-repos.yml` is absent.

## Quadlet and `INDEX_RUNTIME`

`scripts/lib.sh` has `svc start|stop <service>`. `INDEX_RUNTIME=compose` (default) is the previous `dc up -d` / `dc stop` behaviour. `INDEX_RUNTIME=quadlet` runs `systemctl --user start|stop <service>.service`. **The quadlet branch is untested here**; `index-load.yml` sets it. `adm`/`dsh` still use `podman run` on the named volumes, which Quadlet creates as `podman_writer-data`, `podman_reader-data`, `podman_dumps` (matches `VOLP=podman`; change `VolumeName=` if you set another `COMPOSE_PROJECT_NAME`).

Secrets are Podman secrets, never in the unit files. Values are the full auth string:

```
printf 'neo4j/%s' "$READER_PASSWORD" | podman secret create neo4j-reader-auth -
printf 'neo4j/%s' "$WRITER_PASSWORD" | podman secret create neo4j-writer-auth -
```

Ports stay on `127.0.0.1`. Binding the reader to the VM's internal interface needs A5 + A6 first; the writer stays loopback. First start of the reader needs `NEO4J_server_databases_read__only=` empty (see README): use a drop-in `neo4j-reader.container.d/first-start.conf` with `[Container]\nEnvironment=NEO4J_server_databases_read__only=` and remove it after the first `swap.sh`. The writer has no `[Install]`: it never starts at boot.

## When the team VM exists (checklist)

Gated on A5, A6, P7.

1. Install Quadlet files: `cp podman/quadlet/* ~/.config/containers/systemd/ && systemctl --user daemon-reload`; create the two podman secrets above; `systemctl --user start neo4j-reader`; `systemctl --user status neo4j-reader`.
   The podman secret and the GitHub secret must hold the **same** password per instance, and `NEO4J_AUTH` only applies on first init of a data volume: changing a password later needs `neo4j-admin`/`ALTER USER` plus both secrets, not just a restart.
2. On the host: `INDEX_RUNTIME=quadlet bats tests/env.bats` (and confirm ports with `ss -ltn`).
3. Runner on the index host, labels `self-hosted,index-host`: run it as the same user that owns the Quadlet units, with `loginctl enable-linger <user>` and `XDG_RUNTIME_DIR=/run/user/<uid>` in the runner's `.env` file (otherwise `systemctl --user` fails in jobs). `tools/` and `tmp/` persist between runs (`clean: false`); `podman/.env` is written per run and deleted at the end. Register a different runner `self-hosted,podman,fixture-ci` for the bats suite.
4. Runner group: limit the `index-host` runner's group to **selected workflows**: `<owner>/<repo>/.github/workflows/index-load.yml@refs/heads/main`. Otherwise any branch could copy `lint.yml` with `runs-on: [self-hosted, index-host]`.
5. GitHub environments (Settings, Environments), each with **deployment branches limited to the default branch**:
   - `index-build`: secret `INDEX_REPO_TOKEN` (read-only clone token). Used only by the `clone` job.
   - `index-host`: secrets `WRITER_PASSWORD`, `READER_PASSWORD` (plain alphanumeric, `^[A-Za-z0-9]+$`, enforced by the workflow). Used only by `index-load`.
   - No repo-level secrets. The `build` job references none.
6. Create `index-repos.yml` and `applications.yml` in `features/code-index/` (default branch).
7. Dry run: set the repository variable `ALLOW_FIXTURE_LOAD=true`, dispatch `index-build` (from the default branch) with `repos-file=fixtures/index-repos.fixture.yml`; check `index-load` ran after it (it then uses `fixtures/applications.fixture.yml`) and `index-health` shows that run. **Set `ALLOW_FIXTURE_LOAD` back to `false` (or delete it) afterwards**: without it `index-load` refuses the fixture repos file, so fixture data cannot replace the production reader. The fixture dry run will show `util-notify` and `trading-app` as missing until the open decision below is made.
8. Only then enable the real repo list.

## Trust model and known limits

- `index-build` is two-stage: `clone` (environment `index-build`, holds the token, runs no repo code) and `build` (no secrets; repo code can't reach the token). The clone job takes the commit SHA, deletes `.git` (no objects leave the job), runs gitleaks with build.sh's flags and deletes flagged files, reduces `restricted: true` repos to `pom.xml`, writes the SHA to `.index-commit` and uploads `src-<name>` (retention 1 day). `build.sh` uses `.index-commit` for a source dir without `.git` (SHA must be hex) and still runs its own gitleaks pass.
- Symlinks are deleted in the clone job (before gitleaks and the restricted reduction) and are not carried into the index build; `INDEX_REPO_TOKEN` is unset right after the clone, only the git process sees it.
- A clone failure is a `::warning::` for that repo only. Its build leg runs with an unresolvable url, so `build.sh` reports `stale` (last good in the cache) or `missing`.
- A repo `url` that is a local directory (the fixtures) is copied, not cloned; it gets a content-hash as synthetic commit unless it has a `.git`. That is what makes the fixture dry run work.
- `index-load` runs only for `index-build` runs that are successful, from this repo, on the default branch, of `.github/workflows/index-build.yml`, triggered by schedule or dispatch. The `branches: [main]` filter on the trigger cannot be dynamic: change it if the default branch is renamed.
- `index-load` fails unless the downloaded `index-repos` artifact is byte-identical to `index-repos.yml` (or, only with `vars.ALLOW_FIXTURE_LOAD == 'true'`, `fixtures/index-repos.fixture.yml`) in its own default-branch checkout.
- Each build uploads only `out/<name>`; load assembles `out/` from names in the repos file and `load.sh` requires `.repo` to equal the directory name and be listed in `--repos`. Skips cleanly (notice) when the run has no `build-*` artifacts.
- `repos-file` must be a relative path without `..`.
- All actions are pinned to full commit SHAs (tag in the comment). Bump them deliberately.
- `gitleaks` 8.30.1 is verified against the checksums file from the same release (guards corruption, not a compromised release).
- The `quadlet` runtime branch and the Quadlet units are untested on a real host.
- `jqassistant` zip: `fetch-tools.sh` verifies its sha512 against the `.sha512` on Maven Central (corruption/mirror tampering, not a compromised release). Because of A6 (no egress) the index host cannot fetch anything at run time: **pre-seed** the jQA zip contents in `tools/jqassistant`, the jQA plugin repository (`~/.jqassistant/repository`, or the configured location; jQA resolves its plugins from Maven Central at scan time) and the APOC jar for the Neo4j images (`NEO4J_PLUGINS` downloads it on first start).
- Access: `build-*` artifacts (retention 1 day) hold compiled `classes/`/`test-classes/` and `pom.xml` only; the actions cache holds the last-good tarballs. Read access to this tooling repo (artifacts, cache) is read access to all indexed compiled code, and `src-*` artifacts hold the sanitized source for a day. Treat the tooling repo's access list as the access list for the indexed code.
- Tarballs are rejected by `load.sh` if they contain symlinks/special files (`build.sh` strips symlinks while staging).

## Open decision: SNAPSHOT/Nexus resolution in CI (approval A7)

The matrix builds each repo on a fresh runner, so sibling `-SNAPSHOT` dependencies are never in `~/.m2` and no Nexus is configured. Options: (1) a single ordered build job (repos built in dependency order on one runner); (2) publish SNAPSHOTs to Nexus and configure it as a mirror; (3) share `~/.m2` between legs (artifact/cache). Until this is decided the fixture dry run will show `util-notify` and `trading-app` as missing (their `util-base` dependency does not resolve).
