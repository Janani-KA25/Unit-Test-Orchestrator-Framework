# Devin-Maven Integration Feasibility Analysis

## 1. Executive Conclusion

The Maven-side automation is feasible with custom development. The repository
already has reusable analysis, planning, generation, verification, reporting,
state, and guard concepts. It does not contain a Maven plugin or an integration
service, so automatic triggering is not currently implemented.

The preferred production architecture is an internal integration service between
Maven and Devin. Direct Maven-to-Devin calls are technically possible only if
organization policy permits developer/CI processes to hold and use an approved
Devin credential. This must not be assumed.

## 2. Evidence Sources

### Verified in this repository

- `scripts/install-devin-workflow.py` copies `framework/` to target `.devin/`.
- `framework/skills/unit-test-agent/SKILL.md` describes the supervised phase
  sequence, approval points, Java preflight, state, and nested Maven root.
- `framework/skills/ut-analyze/SKILL.md` describes Maven baseline analysis.
- `framework/skills/ut-generate/SKILL.md` describes test generation.
- `framework/skills/ut-verify/SKILL.md` describes Maven verification.
- `framework/skills/ut-report/SKILL.md` describes JaCoCo reporting.
- `framework/skills/ut-guard/UtGuard.java` implements local guard commands.
- `framework/templates/config.json` describes policy values, but the Java guard
  does not parse the JSON file.
- No Maven plugin, `pom.xml`, Devin client, webhook receiver, or service exists
  in the current repository.

### Verified from official Devin API overview documentation

The current official overview describes:

- v3 organization-scoped endpoints under
  `https://api.devin.ai/v3/organizations/*`.
- v3 enterprise endpoints under `https://api.devin.ai/v3/enterprise/*`.
- Service-user credentials with a `cog_` prefix.
- RBAC and organization permissions.
- Session creation and optional `create_as_user_id` attribution.
- Personal access tokens as an alternative where approved.
- Standard HTTP error categories including 400, 401, 403, 404, 429, and 500.

These facts establish that a programmatic API exists in the documented product
surface. They do not prove that the organization's tenant has access, that the
required session capability is enabled, or that a session can directly invoke
this repository's skill and return all required Maven artifacts.

## 3. Capability Classification

| Requirement | Classification | Evidence or next action |
|---|---|---|
| Maven detects changed files | Possible with custom development | Implement revision-aware detector and fixtures |
| Maven creates a JSON manifest | Possible with custom development | Define versioned schema and size limits |
| Maven creates a Devin session | Supported by documented API surface; org access unverified | Obtain service user and test organization session creation |
| Service-user authentication | Supported by documented API surface; permissions unverified | Confirm `cog_` credential, role, and rotation process |
| Enterprise cross-organization administration | Requires Devin Enterprise access | Confirm enterprise subscription and RBAC scope |
| Direct Maven-to-Devin call | Possible with custom development; security approval required | Prefer service boundary for production |
| Internal integration service | Possible with custom development | Deploy, secure, monitor, and operate service |
| Invoke existing repository skill remotely | Requires further investigation | Confirm session prompt/workspace/skill context contract |
| Retrieve session status | Requires API contract verification | Confirm exact v3 endpoint, states, polling, and retention |
| Retrieve agent test results | Requires further investigation | Define result adapter and artifact contract |
| Cancel timed-out session | Requires API contract verification | Confirm cancellation endpoint and permissions |
| Detect affected production classes | Possible with custom development | Define language/path/rename behavior |
| No-change fast path | Possible with custom development | Unit and Maven Invoker tests |
| Duplicate prevention | Possible with custom development | Service idempotency store and key design |
| Maven lifecycle binding | Supported by Maven plugin model | Create separate plugin module and test it |
| IDE-independent operation | Possible with custom development | Maven CLI contract plus environment configuration |
| CI/CD operation | Possible with custom development | Workload identity and revision inputs |
| Human approval preservation | Supported by current workflow design | Map policy to session terminal states |
| Full SonarQube validation | Requires organization tooling and policy | Current workflow cannot run `mvn sonar` by permission |
| Existing `UtGuard` threshold enforcement | Not currently supported | Implement JSON loading and threshold comparison later |
| Reliable flakiness detection | Not currently supported | Fix Surefire XML parsing before automation |

## 4. Maven Integration Options

### Option A: Custom Maven plugin, direct Devin API

The plugin runs in a lifecycle phase or explicit goal and sends requests directly
to Devin. It minimizes infrastructure but distributes credential handling,
API compatibility, retries, and audit logic across every build environment.

Use only for a controlled proof of concept or a tightly managed CI runner.

### Option B: Custom Maven plugin plus integration service

The plugin submits a signed request to an internal service. The service owns
Devin credentials, organization policy, idempotency, session polling, and audit.
This is the recommended architecture.

### Option C: CI-only integration service

Local Maven runs only a dry-run manifest. CI submits the request after checkout.
This provides the strongest control and lowest developer credential risk, but it
does not provide immediate local automation.

## 5. Lifecycle Phase Recommendation

Start with an explicit goal rather than an automatic default lifecycle binding:

```text
mvn devin-unit-test:generate
```

Once stable, a profile may bind the goal to a lifecycle phase such as
`validate` or `test`, but automatic binding must be opt-in. A goal bound before
compilation can detect changes and submit the request; a later verification goal
can consume the agent result and enforce tests/coverage.

Avoid binding generation to `test` if the agent itself invokes Maven, because
that can recursively trigger the plugin. Use a skip property for agent-created
builds, or separate generation and verification goals.

## 6. Required Proof of Concept

The first proof of concept should:

1. Use a disposable repository with one Java class.
2. Use a non-production Devin service user or approved PAT.
3. Create a session with a fixed prompt and repository context.
4. Poll the documented status endpoint.
5. Capture only status and a redacted result.
6. Time out and reconcile a deliberately interrupted request.
7. Verify the same request does not create two sessions.
8. Revoke the credential and confirm failure is safe.

Do not begin unattended test generation until this proof proves session
lifecycle, workspace access, result retrieval, and auditability.

## 7. Current Repository Reuse

Reusable without changing its role:

- Supervisor phase model and stop points.
- Java-only preflight instruction.
- Nested Maven project-root guidance.
- Rules and 28-rule SonarQube conventions.
- Plan, state, backlog, class-report, and run-summary concepts.
- `UtGuard` command vocabulary as a local adapter boundary.
- Failure classifications and test-only retry policy.

Requires hardening before automated use:

- Configuration loading and threshold enforcement.
- Surefire XML parsing and flakiness detection.
- Snapshot comparison and tamper detection.
- State schema and phase normalization.
- Report and approval artifact naming.
- Audit log schema.
- Structured result output.

Requires new components:

- Maven plugin.
- Change detector and manifest schema.
- Devin client or integration service.
- Idempotency store.
- Authentication/authorization adapter.
- Session status/result adapter.
- CI/IDE configuration.

## 8. Feasibility Exit Criteria

Proceed to implementation only when the organization confirms:

- API product access and base URL.
- Organization ID and service-user creation process.
- Required RBAC permissions.
- Session creation with repository/workspace context.
- Skill or playbook invocation mechanism.
- Status, result, artifact, and cancellation endpoints.
- Allowed source-data handling and retention.
- Approved secret-management mechanism.
- Build-gating policy for no-change, timeout, and below-coverage results.
