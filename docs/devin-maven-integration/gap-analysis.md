# Current vs Proposed Architecture Gap Analysis

## 1. Summary

The existing repository is a supervised Devin skill package. The target is an
automated, Maven-triggered integration with controlled external communication.
The current rules, skills, plans, guard vocabulary, and reporting concepts are
reusable, but a Maven/plugin/service boundary and reliable machine-readable
contracts must be added.

## 2. Comparison Table

| Area | Current implementation | Proposed implementation | Required changes |
|---|---|---|---|
| Workflow initiation | User invokes `/unit-test-agent` or `@skills:unit-test-agent` | Maven goal or CI invokes an authenticated trigger | Add plugin and trigger contract |
| Change detection | No executable detector; agent scans repository | Revision-aware detector creates manifest | Add detector, schema, fixtures |
| Maven integration | Maven commands are written in skills; no plugin or `pom.xml` here | Custom plugin invokes detector and adapter | New Maven plugin module |
| Devin connectivity | No API client or service | Service user/API through integration service | Verify API and add client/service |
| Agent triggering | Devin skill routing is manual/prompt-driven | Service creates or reuses approved Devin session | Session contract and idempotency |
| Test generation | Existing `ut-generate` skill, approval-gated | Manifest-scoped automatic or policy-gated generation | Add automation context and policy modes |
| Test execution | Agent instructions run Maven | Plugin/service consumes structured verification result | Result adapter and parser hardening |
| Coverage validation | JaCoCo instructions and `UtGuard coverage` parser | Versioned threshold adapter with policy result | Load config, parse XML correctly, enforce targets |
| Security | Devin permissions and written guardrails | Workload identity, service user, allow-list, signing, secret manager | Security architecture and service controls |
| IDE compatibility | Devin IDE skill path only | Same Maven contract from any IDE or CI | Neutral config and environment contract |
| Error handling | Human triage instructions and guard exit codes | Structured terminal states, retries, timeout, cancellation | Result schema and reconciliation |
| Reporting | Markdown plans/reports and audit log | Correlation-linked machine-readable result plus reports | Normalize artifacts and audit schema |
| State management | JSON state interpreted by agent; no validator | Versioned state and idempotency records | Define schema and transition validator |
| Duplicate prevention | Not implemented | Service-side idempotency per revision/manifest | Add persistent store and tests |
| Change safety | Snapshot writes hashes but `check` does not compare them | Post-run diff and manifest integrity enforcement | Harden guard and plugin checks |
| SonarQube | 28 rules documented; local guard is partial | Approved scan/result adapter or explicit CI gate | Confirm organizational scan path |
| Build tool support | Maven execution only; Gradle root discovery is descriptive | Explicit Maven scope, later adapters if needed | Do not claim Gradle automation initially |

## 3. Reusable Components

### Reuse directly as policy or documentation

- `ut-guardrails.md` safety and stop rules.
- `ut-test-conventions.md` Java and extracted SonarQube rules.
- `ut-analyze`, `ut-plan`, `ut-generate`, `ut-verify`, `ut-report`, and triage
  phase responsibilities.
- `config.json` shape after its runtime semantics are clarified.
- Plan, backlog, class report, run summary, and state concepts.

### Reuse after hardening

- `UtGuard.java` command vocabulary and Java-only dependency model.
- Snapshot logic after scope and comparison are made reliable.
- Surefire result logic after XML parsing is corrected.
- Coverage logic after XML parsing and target enforcement are corrected.
- Audit logging after the record schema is normalized.
- Permissions after path and allowed-operation inconsistencies are resolved.

### Replace or add

- Add a Maven plugin.
- Add change detector and manifest generator.
- Add service/API client.
- Add status, result, cancellation, and artifact adapter.
- Add idempotency store.
- Add authentication and secret-management integration.
- Add structured output and CI reporting.

## 4. Current Implementation Defects Relevant to Automation

1. `config.json` is described but not loaded by `UtGuard.java`.
2. Coverage targets and class overrides are not enforced by the guard.
3. Surefire failure parsing is unreliable for ordinary XML.
4. Snapshot output is not compared by `check`.
5. The check command is heuristic and does not implement all documented Sonar
   rules or semantic checks.
6. State phase names differ across templates and skills.
7. Approval artifact names differ between supervisor text and guard behavior.
8. Coverage/report artifact names differ between skills and templates.
9. Audit log formats differ across logging code paths.
10. The installer does not validate Java, Maven, or target project structure.
11. The permission pattern and written restrictions differ for existing tests and
    `unit-test-java/` versus `unit-test-agent/` paths.
12. The current workflow has no structured terminal result for a remote caller.

## 5. Priority Classification

| Priority | Gap | Reason |
|---|---|---|
| P0 | Devin API/session capability verification | Cannot design a working trigger without it |
| P0 | Credential and authorization model | Automation otherwise creates unacceptable access risk |
| P0 | Idempotency and terminal status contract | Prevents duplicate sessions and ambiguous builds |
| P1 | Maven plugin and manifest | Required trigger surface |
| P1 | Result/status adapter | Required to map agent work to Maven |
| P1 | Surefire parser and state normalization | Required for trustworthy automation |
| P1 | Coverage loading and enforcement | Required for reliable quality gate |
| P2 | CI and IDE packaging | Makes integration broadly usable |
| P2 | Dashboards and operational tooling | Required for production support |
| P3 | Gradle support | Outside current Maven objective |

## 6. Migration Strategy

1. Keep the manual Devin skill workflow unchanged as a fallback.
2. Add a dry-run manifest goal that never contacts Devin.
3. Add a proof-of-concept API adapter with explicit opt-in.
4. Add service-side idempotency and structured status.
5. Run automatic analysis but retain human generation approval.
6. Add unattended generation only for allow-listed repositories and policies.
7. Add build gating after coverage, result, and timeout semantics are proven.
8. Keep the manual command available for incident recovery and unsupported
   projects.
