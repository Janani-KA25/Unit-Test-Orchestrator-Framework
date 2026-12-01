# Automated Integration Flows

This document describes proposed execution paths. Existing behavior is marked
**current**; all Maven trigger, service, and remote-session steps are proposed
until validated by an approved proof of concept.

## 1. Common Trigger Contract

A trigger should contain:

- Repository identity.
- Base and head revisions.
- Project root.
- Changed-file list or a request for server-side detection.
- A manifest hash.
- Requested workflow name and policy mode.
- Correlation ID.
- Idempotency key.
- Expiry timestamp and nonce.

It must not contain raw access tokens, unrelated source files, credentials, or
unbounded build logs.

## 2. Overall Proposed Flow

```mermaid
sequenceDiagram
    participant D as Developer/CI
    participant M as Maven plugin
    participant S as Integration service
    participant V as Devin API
    participant A as Unit-test agent
    participant B as Maven build
    participant C as Coverage adapter

    D->>M: Run Maven lifecycle/goal
    M->>M: Detect changed production Java files
    alt No relevant changes
        M-->>D: Continue normal Maven build
    else Relevant changes
        M->>M: Build and validate manifest
        M->>S: Authenticated trigger + idempotency key
        S->>S: Authorize repository and deduplicate
        S->>V: Create/reuse Devin session
        V->>A: Start unit-test workflow
        A->>A: Analyze, plan, gate, generate, verify
        A-->>S: Agent status/result
        S-->>M: Structured terminal status
        M->>B: Compile and run tests
        B-->>M: Surefire result
        B-->>C: JaCoCo XML
        C-->>M: Coverage result
        M-->>D: Build outcome and correlation ID
    end
```

## 3. Scenario 1: No Source-Code Changes

1. Maven starts the configured integration goal.
2. The plugin confirms automation is enabled and reads the explicit base/head
   revision context.
3. Change detection excludes tests, generated files, `.devin`, `target`, and
   non-production paths.
4. No relevant Java production files are found.
5. The plugin does not create a Devin request.
6. The plugin emits a local `NO_CHANGE` decision and correlation ID.
7. Maven continues its normal lifecycle.
8. The final result is the ordinary Maven result.

**Expected output:** No remote session, no generated tests, no credential use,
normal Maven behavior.

**Failure handling:** If revision context is missing, fail according to policy;
do not assume the whole repository changed unless explicitly configured.

## 4. Scenario 2: Source-Code Changes Detected

1. Maven starts the goal.
2. The plugin validates repository and revision identity.
3. The detector finds changed production Java files.
4. It maps files to affected classes and candidate test classes.
5. It creates a bounded manifest and calculates its hash.
6. The plugin derives an idempotency key from repository, revision, and manifest.
7. The request is authenticated and sent to the service.
8. The service validates signature, repository authorization, policy, and
   concurrency.
9. The service creates or reuses one Devin session.
10. Devin receives the manifest and starts the existing supervisor.
11. The supervisor performs Java preflight and locates the Maven root.
12. The supervisor reads rules, conventions, configuration, and state.
13. The agent analyzes affected classes and existing tests.
14. The agent creates or updates a backlog and asks for class selection unless
    unattended policy explicitly permits selection.
15. The plan is generated and approval is requested according to policy.
16. The agent generates only approved test files.
17. Maven or the agent runs compilation and focused tests.
18. Coverage is measured and mapped to the result contract.
19. The service returns a structured terminal status.
20. The plugin maps the status to Maven success, warning, or failure.

**Expected output:** Correlated manifest, session, test, verification, coverage,
and audit records.

## 5. Scenario 3: Test-Generation Failure

1. The session reaches generation and fails to create the approved test.
2. The agent classifies the issue as `TEST_BUG`, `PLAN_ERROR`, `ENVIRONMENT`, or
   unknown.
3. For a test bug, the agent may make a bounded test-only correction.
4. For a plan error, the plan must be revised and approved again.
5. For an environment or unknown failure, the agent stops and reports evidence.
6. The service records the terminal failure and retry count.
7. Maven receives `AGENT_FAILED` or a policy-specific warning/failure.
8. No production source is modified.

**Expected output:** Failure classification, preserved plan and audit records,
correlation ID, and no silent retry beyond the configured limit.

## 6. Scenario 4: Compilation or Test Execution Failure

1. Generated test output is checked against the manifest and plan.
2. Maven runs `test-compile`.
3. If compilation fails, the result is classified separately from a test failure.
4. If compilation succeeds, the focused test runs.
5. A failing test is triaged as test bug, plan error, suspected production bug,
   or environment failure.
6. Test-only fixes may be retried under policy.
7. Production fixes are never made by this workflow.
8. The final status includes compile/test evidence and retry count.

**Expected output:** Distinct `COMPILE_FAILED` or `TEST_FAILED` result, rather
than an ambiguous agent failure.

## 7. Scenario 5: Coverage Below Threshold

1. Maven produces JaCoCo XML.
2. The adapter verifies presence and freshness.
3. The adapter parses affected-class line and branch counters.
4. It loads the effective global or class-specific thresholds.
5. It compares measured values with policy.
6. If below target, the policy chooses one of:
   - fail the build;
   - warn and mark below-target with justification;
   - request an approved coverage-extension loop.
7. The result is returned with measured values, targets, and uncovered areas.

**Current limitation:** The existing `UtGuard` reports coverage but does not load
`config.json` or enforce its thresholds. The proposed adapter must not claim
threshold enforcement until this is corrected and tested.

## 8. Scenario 6: Devin Authentication or Connection Failure

1. The plugin creates a request but cannot authenticate or connect.
2. The service or API returns an authentication, authorization, network, or rate
   limit error.
3. The integration records the error without logging credentials.
4. It applies the configured fail-open/fail-closed policy.
5. In fail-open mode, Maven continues without generated tests and emits a clear
   warning. In fail-closed mode, Maven fails with a remediation message.
6. No duplicate session is created during automatic retry.

Official Devin API overview error categories include `401`, `403`, `404`, `429`,
and `500`; the adapter should preserve category without exposing response
secrets.

## 9. Scenario 7: Agent Timeout or Interruption

1. The plugin or service starts a session with a correlation ID and deadline.
2. The poller observes progress until terminal status or timeout.
3. At timeout, it attempts an approved cancellation or marks the session
   `TIMED_OUT` if cancellation is unavailable.
4. A retry is allowed only with the same idempotency key and explicit policy.
5. Interrupted Maven processes reconcile the remote session on the next run.
6. Maven receives a timeout result according to fail policy.

The exact Devin cancellation and status APIs require organizational API
verification.

## 10. Scenario 8: Duplicate Maven Execution

1. Two Maven processes calculate the same repository/revision/manifest key.
2. The service accepts the first request and creates an idempotency record.
3. The second request receives the existing session reference or a stable
   `DUPLICATE_IN_PROGRESS` result.
4. No second agent session is created.
5. Both callers can observe the same terminal result according to authorization.
6. Stale idempotency records expire only under documented retention rules.

Local filesystem locking may supplement but must not replace service-side
idempotency in CI or multi-host execution.

## 11. Scenario 9: Execution from Devin IDE

1. The user invokes the existing skill or the Maven goal within Devin IDE.
2. Repository and workspace identity are resolved explicitly.
3. The agent can use repository context already available to Devin.
4. Human approval remains present unless repository policy explicitly permits
   unattended operation.
5. Maven runs from the nested project root.
6. Results are written to the same state, report, and audit paths.

The IDE is an execution context, not a substitute for an integration contract.

## 12. Scenario 10: Execution from External IDE

1. IntelliJ, Eclipse, VS Code, or another IDE invokes Maven.
2. Maven obtains repository and revision context from the configured VCS/CI
   adapter.
3. The plugin uses configured workload authentication or calls the service.
4. The service creates the Devin session independently of the IDE.
5. The agent operates in the approved workspace.
6. Maven receives the structured result.

No IDE-specific Devin extension should be required for the portable path.

## 13. Scenario 11: CI/CD Execution

1. CI checks out the repository at a known head revision.
2. CI supplies the base revision, head revision, repository ID, and project root.
3. Maven executes the integration goal.
4. The plugin creates a manifest and idempotency key.
5. CI workload identity authenticates to the integration service.
6. The service uses its managed Devin credential.
7. The agent runs under repository policy.
8. CI collects structured result, reports, audit reference, and correlation ID.
9. Branch or pull-request policy maps the result to a check, warning, or failure.
10. Retries reuse idempotency and do not create duplicate sessions.

## 14. State and Status Flow

```mermaid
stateDiagram-v2
    [*] --> DISABLED
    DISABLED --> NO_CHANGE: no relevant source change
    DISABLED --> MANIFEST_READY: relevant change
    MANIFEST_READY --> REQUESTED: authenticated trigger
    REQUESTED --> IN_PROGRESS: session accepted
    REQUESTED --> DUPLICATE: existing idempotency key
    IN_PROGRESS --> WAITING_APPROVAL: policy requires human gate
    WAITING_APPROVAL --> IN_PROGRESS: approved
    WAITING_APPROVAL --> CANCELLED: rejected or expired
    IN_PROGRESS --> GENERATED: tests written
    GENERATED --> VERIFIED: compile and tests pass
    GENERATED --> FAILED: generation or verification failure
    VERIFIED --> COVERAGE_PENDING: JaCoCo required
    COVERAGE_PENDING --> VERIFIED: threshold passes
    COVERAGE_PENDING --> BELOW_TARGET: policy permits report
    COVERAGE_PENDING --> FAILED: policy fails build
    IN_PROGRESS --> TIMED_OUT: deadline reached
    IN_PROGRESS --> FAILED: terminal agent error
    DUPLICATE --> VERIFIED: existing run passed
    DUPLICATE --> FAILED: existing run failed
```

These statuses are proposed integration statuses. They must be mapped from the
actual Devin API and agent artifacts during implementation.

## 15. Recovery Matrix

| Condition | Retry | Maven result | Human action |
|---|---|---|---|
| No relevant changes | No | Continue | None |
| Temporary HTTP 429/5xx | Bounded with backoff | Policy dependent | Review after retry exhaustion |
| 401/403 | No automatic credential retry | Fail or warn | Fix identity/permissions |
| Invalid manifest | No | Fail | Correct plugin/configuration |
| Duplicate key | Reuse existing | Existing result | None unless stale |
| Agent test bug | Bounded test-only retry | Pending/fail after limit | Review failure |
| Plan mismatch | No silent retry | Stop | Approve revised plan |
| Compile failure | No production edit | Fail | Fix test or project issue |
| Coverage below target | Policy loop or fail | Fail/warn | Approve exception or add tests |
| Timeout | Reconcile/cancel | Policy dependent | Inspect remote session |
