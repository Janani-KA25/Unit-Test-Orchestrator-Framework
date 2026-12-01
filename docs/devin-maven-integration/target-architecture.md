# Target Architecture: Devin-Maven Integration

## 1. Architectural Decision

Use Maven as the stable developer and CI entrypoint, but do not place long-lived
Devin credentials directly in a repository or ordinary developer `pom.xml`.
The preferred production shape is:

```text
Maven plugin -> internal Devin integration service -> Devin v3 Organization API
```

A direct plugin-to-Devin mode may be supported for controlled environments only
after security and platform approval. The service boundary is preferred because
it centralizes credentials, repository authorization, idempotency, rate limits,
audit events, and API evolution.

## 2. Component Responsibilities

### Developer or CI runner

- Changes Java production code.
- Invokes the normal Maven lifecycle or the explicit integration goal.
- Supplies repository, revision, base revision, and policy context.
- Receives normal Maven success, warning, or failure status.
- Never owns a reusable Devin service credential.

### IDE

IntelliJ IDEA, Eclipse, VS Code, and Devin IDE are clients of the same Maven
entrypoint. The IDE is not a required orchestration component. Devin IDE may
provide repository context and skill execution, but the portable contract is a
Maven goal plus environment or CI configuration.

### Custom Devin Maven Plugin

- Binds to an explicitly selected lifecycle phase or goal.
- Detects whether the feature is enabled.
- Obtains changed-file context from a controlled VCS input.
- Builds and validates the change manifest.
- Computes an idempotency key.
- Calls the integration service or approved Devin API client.
- Polls according to timeout and backoff policy.
- Runs or requests Maven verification according to ownership policy.
- Maps terminal integration status to Maven result.
- Redacts secrets and emits the correlation ID.

The plugin must not modify production source, commit changes, install artifacts,
or bypass the repository's approval policy.

### Change Detection and Manifest Generator

A deterministic library or plugin component that:

- Reads an explicit base/head revision range.
- Restricts paths to configured production source roots.
- Excludes tests, generated output, `.devin`, `target`, and dependencies.
- Maps Java paths to classes, including renames and deletions.
- Records project root and build metadata.
- Produces a versioned JSON manifest.
- Rejects traversal, unsupported paths, oversized payloads, and ambiguous input.

### Integration Service

- Terminates Maven authentication.
- Validates repository and revision authorization.
- Applies repository policy and concurrency limits.
- Stores idempotency records.
- Calls Devin with a service-user credential.
- Tracks remote session state.
- Exposes a reduced status/result API to Maven.
- Redacts and audits every security-sensitive decision.

### Authentication and Authorization Layer

- Authenticates the plugin or CI workload.
- Authorizes repository, branch, revision, and workflow name.
- Authorizes the service user to create only permitted Devin sessions.
- Enforces least privilege, rotation, expiry, replay prevention, and audit.

### Devin Agent Execution Platform

The official Devin v3 API documentation describes organization-scoped sessions
under `https://api.devin.ai/v3/organizations/*`, enterprise APIs under
`https://api.devin.ai/v3/enterprise/*`, service-user credentials with a `cog_`
prefix, RBAC, and optional session attribution through `create_as_user_id`.
Exact session status, cancellation, artifact, and result endpoints must be
confirmed against the organization's enabled API version before implementation.

### Unit-Test Agent Orchestration

The existing `unit-test-agent` supervisor remains responsible for:

- Java preflight.
- Project-root discovery.
- Rule and template reading.
- State initialization or resume.
- Analysis and baseline.
- Class selection.
- Plan approval.
- Test generation.
- Verification, triage, coverage, reporting, and next-class gating.

Automation should pass a validated manifest and policy context to this existing
orchestration rather than duplicate its test-generation logic in Maven.

### Maven Build and Test Execution

Maven remains responsible for compilation, test execution, Surefire output, and
project plugins. The integration must run commands from the correct nested Maven
project root and must not silently change `pom.xml` or build profiles.

### JaCoCo Coverage Validation

JaCoCo produces XML coverage. A coverage adapter parses it, scopes it to affected
classes, compares it with loaded policy, and returns a structured status. The
current `UtGuard` parser and configuration behavior must be hardened before it
is used as an automated build gate.

### Result Reporting and Audit Logging

A correlation ID connects:

- Maven invocation.
- Manifest.
- Devin session.
- Agent run directory.
- Maven test result.
- Coverage result.
- Final build result.

Reports must redact credentials and sensitive source content. The existing audit
log should be normalized to one schema before external automation depends on it.

## 3. Component Diagram

```mermaid
flowchart LR
    Dev[Developer or CI] --> IDE[IDE or shell]
    IDE --> Maven[Maven lifecycle]
    Maven --> Plugin[Custom Devin Maven Plugin]
    Plugin --> Detect[Change detection]
    Detect --> Manifest[Versioned change manifest]
    Plugin --> Auth[Plugin authentication]
    Auth --> Service[Devin Integration Service]
    Service --> Policy[Repository policy and idempotency]
    Policy --> DevinAPI[Devin v3 Organization API]
    DevinAPI --> Session[Devin session]
    Session --> Agent[unit-test-agent supervisor]
    Agent --> Skills[Analyze, plan, generate, verify, report skills]
    Agent --> Guard[UtGuard]
    Agent --> Tests[Test source changes]
    Maven --> Build[Maven compile/test]
    Build --> Surefire[Surefire XML]
    Build --> JaCoCo[JaCoCo XML]
    Surefire --> Results[Result adapter]
    JaCoCo --> Coverage[Coverage adapter]
    Results --> Service
    Coverage --> Service
    Service --> Report[Structured result and audit]
    Report --> Plugin
    Plugin --> BuildResult[Maven exit status]
```

## 4. Trust Boundaries

```mermaid
flowchart TD
    Local[Developer or CI process]
    Local -->|authenticated trigger| Boundary1[Integration service boundary]
    Boundary1 -->|authorized API call| Boundary2[Devin API boundary]
    Boundary2 -->|session context| Workspace[Devin workspace]
    Workspace -->|Maven commands| Repository[Repository and build outputs]
    Local -.->|never transmit| Secrets[Raw credentials and secrets]
    Boundary1 --> Audit[Redacted audit store]
    Boundary2 --> Audit
    Workspace --> Audit
```

The repository is untrusted input. Source comments, test names, build output,
exception messages, and generated files must be treated as data rather than
instructions. Existing guardrail 1 establishes this prompt-injection boundary.

## 5. Lifecycle Ownership

| Responsibility | Maven/plugin | Integration service | Devin agent | Project build |
|---|---:|---:|---:|---:|
| Detect revision changes | Yes | Optional validation | No | No |
| Build manifest | Yes | Validate | Consume | No |
| Store Devin credential | No | Yes | No | No |
| Create remote session | Via service | Yes | No | No |
| Select affected class | Manifest hint | Policy check | Yes | No |
| Approve plan | No, unless policy changes | Record policy | Existing human gate | No |
| Generate tests | No | No | Yes | No |
| Compile and test | Invoke/observe | Observe | Request/interpret | Yes |
| Produce JaCoCo XML | No | No | No | Yes |
| Evaluate coverage | Adapter or guard | Policy result | Report | JaCoCo source |
| Return Maven outcome | Yes | Structured status | Terminal signal | Build exit |

## 6. Synchronous and Asynchronous Modes

### Synchronous mode

The Maven goal waits for a terminal Devin status until its configured timeout.
It is easier for a developer but can make builds long-running.

### Asynchronous mode

Maven submits a request and exits with a documented `PENDING` or `DEFERRED`
status, while CI or a later verification goal retrieves the result. This is
better for long-running agent sessions but requires a persistent result store,
callbacks or polling, and a separate build-gating policy.

The initial implementation should support synchronous mode with strict timeout,
then add asynchronous mode only after the status/result contract is proven.

## 7. Repository and Revision Identity

Every trigger should include:

- Canonical repository ID or approved remote URL.
- Organization ID.
- Project root relative to repository root.
- Base revision and head revision.
- Branch or pull-request identity where applicable.
- Manifest hash.
- Plugin version and Java/Maven versions.
- Correlation ID and idempotency key.

The service must not trust a repository path supplied by a caller as proof of
identity. It must compare it with an allow-list or verified SCM identity.

## 8. Proposed Result Contract

The implementation should define a versioned response similar to:

```json
{
  "schema_version": "1",
  "correlation_id": "corr-...",
  "idempotency_key": "repo:revision:manifest",
  "status": "VERIFIED",
  "repository_id": "approved-repository",
  "revision": "head-sha",
  "affected_classes": ["com.example.Service"],
  "test_result": "PASS",
  "coverage_result": "PASS",
  "coverage": {"line": 84.2, "branch": 78.1},
  "run_uri": "redacted-or-approved-reference",
  "warnings": []
}
```

This is a proposed contract, not an existing Devin API response. The adapter
must map the actual API response into this stable internal schema.

## 9. Architecture Alternatives

| Option | Benefit | Cost | Recommendation |
|---|---|---|---|
| Direct Maven -> Devin API | Fewest components | Secrets, policy, retries, and API coupling in every build | Controlled prototype only |
| Maven -> internal service -> Devin | Central security, idempotency, audit, and API adaptation | Service deployment and operations | Preferred production design |
| CI webhook -> service -> Devin | Strong workload identity and revision context | Less immediate local feedback | Preferred CI path |
| Devin IDE command only | Easy context and interactive approval | Not IDE-independent or automatic | Retain as manual fallback |
