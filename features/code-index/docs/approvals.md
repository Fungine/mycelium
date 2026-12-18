# Approvals (TODO)

Fill in **Requested** with the date each request was submitted, and update **Status** when it is decided. Tasks 1–14 of the pilot plan run against fixture repos and need no approvals. A1 and A2 must be granted before the real-repo pilot (Task 15).

| ID | Approval | Approver | Blocks | Fallback if refused | Status | Requested |
|---|---|---|---|---|---|---|
| A1 (D1) | GPL tools (jQAssistant, Neo4j CE) for **internal** use only, never shipped | Legal / OSPO | F1 and everything on it | Graphify (MIT/Apache) as primary index, or code-graph-rag (MIT, pre-1.0); ArcadeDB (Apache-2.0) as the graph DB, which needs evaluation | TODO |  |
| A2 (D6) | AI policy: code structure and snippets may be sent to the model provider | Security / AI governance | F2 skill, F8, F9 | The index, queries and reports still work without AI. The skills run only with an approved or self-hosted model | TODO |  |
| A3 (D4) | JaCoCo agent in long-running environments (staging, UAT; prod optional), file mode for batch jobs, port 6300 internal | Ops / environment owners | F6 runtime part | Static-only dead code: no Tier 0, everything at least Tier 1 (deprecate, then measure) | TODO |  |
| A4 | Context-tracker Java agent in dev, CI and staging | Ops / app owners | F5 | DEBUG logging plus the in-app hooks library (F5 approach A) | TODO |  |
| A5 | A team VM for Neo4j (writer and reader), a CI runner, and **backed-up artifact storage** for runtime files and last-good build outputs | Platform / infra | Team rollout after the pilot | The pilot stays local; no shared index | TODO |  |
| A6 | Network: reader reachable on the internal network only, **no egress** from the Neo4j host | Network / security | Team rollout | No team rollout without it (X-05) | TODO |  |
| A7 | Read tokens for all repos and Nexus; write access to a **staging** Maven repo for `-verify-` snapshots | Platform | F1, F2 verification | Without the staging repo there is no downstream verification; impact reports only | TODO |  |
| A8 | Add a small caller workflow for `verify-downstream.yml` to each util/API repo, plus permission for the tooling repo's workflows to read all repos | Platform / util owners | F2 verification | Run verification from the tooling repo with `workflow_dispatch` only | TODO |  |
| A9 | Owner and process for gitleaks findings, plus the list of restricted repos | Security | F1 build job | Keep running gitleaks but drop the findings; no repo can be marked restricted, so everything is indexed or nothing is | TODO |  |
