# Automated Devin-Maven Integration Implementation Plan

## Purpose

This plan evolves the current supervised Devin skill workflow into an optional,
Maven-triggered integration. It is planning-only. No application, Maven plugin,
skill, guard, or configuration code is changed by this planning exercise.

The recommended design preserves the current unit-test agent as the test
orchestration engine and adds a controlled integration boundary around it. Maven
must remain able to run normally when automation is disabled, when no relevant
source changes exist, or when the external Devin service is unavailable and the
configured policy is fail-open.

## Current Findings

The repository currently provides:

- A Python installer that copies `framework/` to a target `.devin/` directory.
- A Devin supervisor skill with analysis, planning, generation, verification,
  reporting, status, and triage skills.
- A Java `UtGuard` source-file utility for snapshots, plan approval, local test
  checks, result recording, coverage parsing, and audit events.
- Maven-oriented analysis, test, Surefire, and JaCoCo instructions.
- Three explicit human gates: class selection, plan approval, and next-class
  selection.

It does not currently provide:

- A Maven plugin in the current checkout.
- A change detector or change manifest.
- A Devin API client or integration service.
- An automatic agent-session trigger.
- A reliable session-status/result adapter.
- A full SonarQube execution path.
- A machine-enforced state schema or idempotency protocol.

`pom.xml` is not present in this orchestrator repository. Maven configuration
must therefore be implemented and tested in a separate plugin module or a
consumer project; it cannot be inferred from this repository alone.

## Target Outcome

A developer or CI system runs a normal Maven command. The integration:

1. Detects whether relevant Java production changes exist.
2. Continues normally without contacting Devin when none exist.
3. Creates a bounded, sanitized change manifest when relevant changes exist.
4. Authenticates to an approved integration boundary.
5. Starts or reuses one Devin unit-test session for the repository and revision.
6. Waits for a terminal session result according to configured timeout policy.
7. Runs local Maven test and coverage verification.
8. Returns a policy-controlled Maven result.
9. Records an auditable correlation ID and outcome.

## Recommended Work Phases

### Phase 0: Feasibility gate

**Objective:** Verify capabilities and organizational prerequisites before code.

**Activities:**

- Confirm the organization may use the Devin v3 Organization API.
- Confirm service-user creation, `cog_` credential issuance, RBAC, and required
  session permissions.
- Confirm the session-create request can identify the repository/workspace and
  can invoke the intended skill or playbook.
- Confirm session status, event, result, cancellation, and artifact retrieval
  endpoints and their retention limits.
- Confirm whether the agent can execute in the developer workspace, a remote
  Devin workspace, or a CI-created workspace.
- Confirm whether a direct Maven-to-Devin call is approved or whether a company
  integration service is mandatory.

**Deliverables:** Capability decision, API contract, organization prerequisites,
security owner, and a proof-of-concept session.

**Acceptance criteria:** A non-production proof of concept creates one bounded
session, observes its status, obtains a terminal result, and proves repository
authorization without exposing credentials.

**Risks:** API access may be unavailable, session creation may not support the
required skill context, or result retrieval may not expose build artifacts.

**Validation:** Use a disposable repository and a non-production service user.

### Phase 1: Target architecture and policy

**Objective:** Approve boundaries and failure semantics.

**Activities:**

- Select direct plugin-to-Devin or plugin-to-service architecture.
- Define fail-open versus fail-closed behavior for each policy mode.
- Define repository identity, revision identity, workspace identity, and
  correlation ID formats.
- Define one-request-per-revision idempotency rules.
- Define human approval policy for test generation and production-impacting
  changes.
- Define retention, audit, privacy, and redaction requirements.

**Deliverables:** Approved architecture, API contract, threat model, policy
matrix, and sequence diagrams.

**Acceptance criteria:** Security, platform, Maven, and unit-test owners approve
the boundary and all terminal states have a defined Maven outcome.

**Dependencies:** Phase 0.

### Phase 2: Maven plugin skeleton

**Objective:** Add a standard Maven plugin without changing normal Maven behavior.

**Activities:**

- Create a separate Maven plugin module using `maven-plugin-api` and the
  configured Maven Plugin Plugin version.
- Define a goal such as `devin-unit-test:generate`.
- Bind the goal only through explicit profile/configuration at first.
- Add parameters for enablement, mode, service URL, organization ID, timeout,
  polling interval, fail policy, repository identity, and credential source.
- Use Maven logging and `MojoExecutionException`/`MojoFailureException`
  consistently.
- Ensure no secret values are printed.

**Deliverables:** Installable plugin, plugin descriptor, configuration schema,
unit tests, and a no-op mode.

**Acceptance criteria:** The plugin runs in a sample Maven project, has no
observable effect when disabled, and preserves normal lifecycle exit codes.

**Dependencies:** Phase 1.

**Risks:** Lifecycle binding can cause recursive builds or duplicate triggers.

**Validation:** Maven Invoker Plugin tests for enabled, disabled, and malformed
configuration cases.

### Phase 3: Change detection and manifest

**Objective:** Detect relevant production changes deterministically.

**Activities:**

- Determine changed files from an explicit revision range supplied by CI or a
  controlled VCS adapter; do not infer arbitrary history in the plugin.
- Restrict relevant paths to configured production source roots and Java files.
- Exclude tests, generated output, `.devin`, `target`, and dependency caches.
- Map changed Java paths to fully qualified classes.
- Detect renames and deletions explicitly.
- Record repository, revision, base revision, project root, changed files,
  affected classes, test candidates, and tool versions.
- Normalize paths and reject path traversal.
- Hash the manifest and attach the correlation ID.

**Deliverables:** Change detector library, manifest JSON schema, fixture suite,
redaction rules, and deterministic mapping tests.

**Acceptance criteria:** No relevant changes produce no Devin request; a changed
production class produces a stable manifest; test-only changes are excluded;
ambiguous mappings are reported for approval.

**Dependencies:** Phase 2.

### Phase 4: Integration service, if required

**Objective:** Isolate credentials and policy from developer Maven processes.

**Activities:**

- Implement an internal HTTPS service if direct plugin access is not approved.
- Accept a signed, bounded trigger request.
- Validate repository allow-list, revision, manifest, and requested workflow.
- Enforce idempotency and concurrency limits.
- Create a Devin session using the approved API client.
- Store only redacted metadata and correlation IDs.
- Expose status and terminal result to the plugin.
- Implement cancellation and timeout reconciliation.

**Deliverables:** Service API, deployment manifest, health checks, dashboards,
runbook, and contract tests.

**Acceptance criteria:** Invalid signatures, unknown repositories, replayed
requests, and unauthorized workflow names are rejected; valid requests are
traceable end to end.

**Dependencies:** Phases 0-3 and security design.

### Phase 5: Authentication and authorization

**Objective:** Protect every trust boundary.

**Activities:**

- Use a service user and least-privilege organization role where approved.
- Store the Devin credential in a CI or enterprise secret manager.
- Never place tokens in `pom.xml`, logs, manifests, prompts, or reports.
- Authenticate Maven to the service with workload identity, mTLS, or a
  short-lived signed token; choose one approved method.
- Authorize repository and branch/revision combinations.
- Add replay protection using request ID, revision, timestamp, and nonce.
- Redact prompts, source snippets, credentials, and personal data.
- Audit authentication decisions and terminal results.

**Deliverables:** Threat model, role matrix, secret rotation runbook, security
tests, and incident-response procedure.

**Acceptance criteria:** A stolen request cannot trigger an unauthorized repo or
workflow; credentials are absent from all normal logs; rotation requires no
source change.

**Dependencies:** Phase 0 and the security review.

### Phase 6: Agent automation contract

**Objective:** Let Devin consume a manifest without losing current guardrails.

**Activities:**

- Add an automation entrypoint that accepts a validated manifest and correlation
  ID through approved session context.
- Preserve Java preflight, project-root discovery, state initialization, and
  one-class scope.
- Define when human approval remains mandatory. Recommended default: the agent
  may analyze and draft automatically, but generation remains approval-gated
  unless the repository policy explicitly permits unattended generation.
- Add machine-readable terminal statuses: `NO_CHANGE`, `WAITING_APPROVAL`,
  `GENERATED`, `VERIFIED`, `FAILED`, `TIMED_OUT`, and `CANCELLED`.
- Make retries bounded and idempotent.

**Deliverables:** Skill contract, prompt/context schema, state transition table,
workflow policy configuration, and session integration tests.

**Acceptance criteria:** A manifest selects only affected classes, duplicate
requests reuse the same run, and terminal state is unambiguous.

**Dependencies:** Phases 3-5.

### Phase 7: Test-generation and verification adapter

**Objective:** Connect agent output to Maven verification.

**Activities:**

- Validate changed files and generated test files against the approved manifest.
- Run `mvn test-compile` and focused tests from the correct project root.
- Record Surefire results using a robust XML parser rather than regex.
- Run a second test execution for flakiness only when policy requires it.
- Run configured formatting/static-analysis checks.
- Keep production-code permissions denied.
- Return structured results rather than parsing human prose.

**Deliverables:** Result schema, Maven adapter, parser tests, and recovery
behavior for partial output.

**Acceptance criteria:** Compilation failure, test failure, flaky result, and
successful verification each map to distinct terminal outcomes.

**Dependencies:** Phases 2 and 6.

### Phase 8: Coverage and build-result propagation

**Objective:** Make coverage a reliable build policy.

**Activities:**

- Parse JaCoCo XML with an XML parser.
- Scope coverage to the affected class and project rather than double-counting
  nested counters.
- Load configured line and branch thresholds.
- Apply class overrides only after validating their rationale and authorization.
- Define missing-report and stale-report behavior.
- Propagate coverage status to the plugin and CI.

**Deliverables:** Coverage adapter, threshold tests, policy configuration, and
Maven result mapping.

**Acceptance criteria:** Below-threshold coverage fails or warns according to
explicit policy; stale/missing reports are distinguishable from zero coverage.

**Dependencies:** Phases 2 and 7.

### Phase 9: IDE-independent configuration

**Objective:** Make the same integration work from Devin IDE, other IDEs, and CI.

**Activities:**

- Keep Maven as the invocation surface.
- Provide a repository configuration file with no secrets.
- Document environment variables or credential-provider names, not values.
- Define local developer mode and CI mode separately.
- Provide a dry-run command that prints the manifest and policy decision.
- Make workspace and repository identity explicit.

**Deliverables:** Configuration reference, examples, IDE-neutral quick starts,
and CI templates.

**Acceptance criteria:** The same Maven goal works from command line, IntelliJ,
Eclipse, VS Code, and CI when their environment prerequisites are satisfied.

**Dependencies:** Phases 2, 5, and 8.

### Phase 10: CI/CD integration

**Objective:** Establish repeatable pipeline execution.

**Activities:**

- Supply base and head revisions from CI rather than relying on local state.
- Run no-change fast path on every configured build.
- Gate Devin automation by branch, label, repository, and changed-path policy.
- Publish correlation IDs, reports, and terminal status as CI artifacts.
- Prevent concurrent duplicate runs per repository/revision.
- Configure timeout, cancellation, and retry policy.

**Deliverables:** CI examples, secret-manager integration, dashboards, and
operational runbook.

**Acceptance criteria:** A retry after a transient failure is safe, a duplicate
pipeline does not create duplicate sessions, and a cancelled pipeline cleans up
or reconciles its remote session.

### Phase 11: End-to-end validation

**Objective:** Prove correctness, security, and operability.

**Activities:**

- Run all no-change, source-change, failure, timeout, duplicate, IDE, and CI
  scenarios in a non-production organization.
- Test authentication failure, authorization failure, API throttling, and
  service outage.
- Verify no source secrets enter prompts or logs.
- Verify normal Maven behavior when the feature is disabled.
- Test service restart and Maven retry recovery.
- Review audit events and report retention.

**Deliverables:** End-to-end test report, performance baseline, security signoff,
production checklist, and rollback plan.

**Acceptance criteria:** All approved scenarios have deterministic outcomes and
no unresolved critical security or data-integrity findings.

## Recommended Sequence

```mermaid
flowchart LR
    F0[0 Feasibility] --> F1[1 Architecture]
    F1 --> F2[2 Plugin skeleton]
    F2 --> F3[3 Change manifest]
    F3 --> F4[4 Integration service]
    F1 --> F5[5 Security]
    F4 --> F6[6 Agent contract]
    F5 --> F6
    F6 --> F7[7 Verification adapter]
    F7 --> F8[8 Coverage]
    F2 --> F9[9 IDE-neutral config]
    F8 --> F10[10 CI/CD]
    F9 --> F10
    F10 --> F11[11 End-to-end readiness]
```

Phase 4 is conditional. If direct Maven-to-Devin access is approved and secure,
the service may be omitted, but the plugin still needs idempotency, credential,
and policy controls.
