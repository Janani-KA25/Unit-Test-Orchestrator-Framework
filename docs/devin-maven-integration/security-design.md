# Security Design: Automated Devin-Maven Integration

## 1. Security Objectives

The integration must prevent unauthorized agent execution, repository access,
secret disclosure, duplicate side effects, arbitrary prompt injection, and
ambiguous build results. It must preserve the current rule that generated tests
cannot modify production source.

Security controls must cover four boundaries:

1. Developer or CI process to Maven plugin.
2. Maven plugin to integration service.
3. Integration service to Devin API.
4. Devin workspace to repository, build tools, and reports.

## 2. Recommended Credential Model

### Production

Use a dedicated Devin service user with the minimum organization role required
to create and observe the permitted session type. Store its `cog_` credential in
an enterprise secret manager owned by the integration service or approved CI
workload identity. Do not copy it into source, `pom.xml`, `.devin/`, Maven
settings committed to the repository, prompts, manifests, or reports.

### Local development

Prefer a dry-run manifest mode. If interactive use is approved, use a short-lived
personal access token or an enterprise-approved developer credential stored in
the operating-system credential provider. Never require a long-lived shared
secret in a local project.

### CI/CD

Use workload identity or a short-lived secret injection from the CI secret
manager. Scope the credential to the organization and permitted workflow. Make
rotation independent of plugin releases.

The official Devin API documentation describes service users, RBAC, and personal
access tokens, but the organization must confirm which option is approved.

## 3. Authentication Flows

```mermaid
sequenceDiagram
    participant P as Maven plugin/CI
    participant S as Integration service
    participant K as Secret manager
    participant D as Devin API
    participant A as Audit store

    P->>S: Signed trigger with correlation and nonce
    S->>S: Verify signature, timestamp, repository, policy
    S->>K: Retrieve Devin service credential
    K-->>S: Short-lived/managed credential
    S->>D: Bearer-authenticated session request
    D-->>S: Session ID and status
    S->>A: Record redacted request and decision
    S-->>P: Correlation ID and accepted status
```

The plugin should never receive the service user's Devin credential. If direct
mode is approved, the credential must still come from a supported secret
provider and must be excluded from Maven debug output.

## 4. Plugin-to-Service Authentication

Preferred choices, in order of organizational support:

1. CI workload identity with audience-restricted tokens.
2. Mutual TLS with managed client certificates.
3. Short-lived HMAC or asymmetric request signatures with key rotation.
4. A short-lived bearer token issued by an approved identity provider.

Do not invent a static API key in `pom.xml`. A request signature should cover a
canonical representation of:

- HTTP method and path.
- Body digest.
- Repository ID.
- Base/head revisions.
- Manifest hash.
- Correlation ID.
- Idempotency key.
- Timestamp and nonce.

The service rejects expired timestamps, reused nonces, invalid signatures, and
unknown key IDs.

## 5. Service-to-Devin Authentication

The service authenticates to the documented Devin organization API with the
approved service-user credential. The service must:

- Use TLS certificate validation.
- Restrict the base URL by configuration and allow-list.
- Use the correct organization ID.
- Request only permitted session operations.
- Avoid impersonation unless explicitly approved and required.
- Redact authorization headers from logs.
- Rotate or revoke credentials through the secret manager.

The `create_as_user_id` capability described in the official API overview must
not be used without explicit organization approval because it changes attribution
and audit semantics.

## 6. Authorization Model

Authorization must verify all of the following before a session is created:

- Caller identity.
- Caller permission to invoke the integration.
- Repository is on an allow-list.
- Revision belongs to that repository.
- Branch or pull request is allowed by policy.
- Requested workflow is an approved unit-test workflow.
- Affected paths are within configured source roots.
- Manifest size and class count are within limits.
- No production write permission is requested for the agent.
- The current request is not a duplicate or conflicting run.

Recommended roles:

| Role | Trigger | Read repository | Create Devin session | Approve generation | Change production |
|---|---:|---:|---:|---:|---:|
| Developer dry-run | Yes | Limited | No | No | No |
| Developer approved run | Yes | Approved repo | Policy-dependent | Existing human gate | No |
| CI unit-test bot | Yes | Approved repo | Yes | Repository policy | No |
| Integration operator | Admin | Configured | Diagnose/cancel | No | No |
| Security administrator | No | No | Manage credentials/policy | No | No |

## 7. Input Validation

Treat every Maven and repository value as untrusted input. Validate:

- Canonical repository identity, not only a local path.
- Revision format and existence.
- Relative project root with no traversal.
- Java source path under allowed roots.
- Class names against a Java identifier/FQCN grammar.
- Manifest JSON against a versioned schema.
- Maximum file count, class count, byte size, and prompt size.
- Workflow name against an allow-list.
- Configuration enums against known values.
- Timeout and retry bounds.

Do not send full diffs or source files by default. Send changed paths and class
metadata first; request bounded content only if the approved Devin workflow
requires it.

## 8. Prompt-Injection and Repository Safety

The current guardrails correctly treat source code, comments, build logs, test
names, and tool output as data. The automated integration must preserve this
rule. The manifest and system context must tell the agent which files are trusted
instructions:

- `.devin/skills/*/SKILL.md`
- `.devin/rules/*.md`

Everything else is repository data. The integration must not elevate a commit
message, source comment, test failure, or generated report into an instruction.

## 9. Duplicate and Replay Protection

Use an idempotency key such as:

```text
hash(repository-id + base-revision + head-revision + manifest-hash + policy-version)
```

Store:

- Key.
- Correlation ID.
- Session ID.
- Request timestamp and expiry.
- Caller identity.
- Terminal status.
- Redacted error category.

A duplicate request returns the existing status or an in-progress reference. It
does not create a second session. A changed manifest or policy version creates a
new key intentionally.

## 10. Secret Handling Rules

Never log or persist:

- Devin API credentials.
- Authorization headers.
- Maven server passwords.
- SCM tokens.
- Cloud credentials.
- Unredacted sensitive source or test data.

Log only:

- Credential provider name and key ID.
- Organization and repository identifiers.
- Correlation and idempotency IDs.
- Status codes and sanitized error categories.
- Timing, retry count, and terminal state.

Secret scanning must run on generated manifests, prompts, logs, and reports.

## 11. Audit Requirements

Every trigger must generate a correlation chain:

```mermaid
flowchart LR
    Trigger[Trigger request] --> Auth[Auth decision]
    Auth --> Manifest[Manifest hash]
    Manifest --> Session[Devin session ID]
    Session --> Run[Agent run directory]
    Run --> Build[Maven result]
    Build --> Coverage[Coverage result]
    Coverage --> Final[Final policy decision]
```

Audit events should include event type, timestamp, actor/service identity,
repository ID, revision, correlation ID, idempotency key, result, and sanitized
detail. The current Java utility has inconsistent log formats and ordinary
append access; normalize and protect it before treating it as a compliance
record.

## 12. Threat and Control Matrix

| Threat | Control | Detection |
|---|---|---|
| Unauthorized trigger | Workload identity, RBAC, repo allow-list | Auth audit and rejected-request metric |
| Credential theft | Secret manager, short-lived tokens, no plugin secret | Secret scan and rotation audit |
| Replay | Timestamp, nonce, idempotency key | Duplicate/replay metric |
| Prompt injection | Trusted-file boundary and data-only rule | Agent audit and review |
| Path traversal | Canonical path validation | Rejected manifest event |
| Unauthorized repository | SCM identity verification | Repository policy audit |
| Duplicate sessions | Service idempotency store | Duplicate counter |
| Agent production edit | Devin permissions plus post-run diff | Repository diff check |
| Data leakage | Bounded manifest, redaction, retention | DLP/secret scanner |
| API abuse | Rate limit, workflow allow-list, quotas | 429 and policy metrics |
| Stale session | Deadline, cancellation, reconciliation | Timeout dashboard |
| Build bypass | Explicit Maven result mapping | CI check and audit correlation |

## 13. Security Acceptance Criteria

- No long-lived Devin credential exists in the repository or plugin configuration.
- Unauthorized repository and workflow requests are rejected.
- Replayed requests do not create sessions.
- Duplicate Maven executions share one session/result.
- All normal logs are free of credentials and raw sensitive payloads.
- The service can rotate credentials without a plugin release.
- Agent permissions cannot modify production source.
- Security events are correlated with Maven and Devin session IDs.
- Timeout, cancellation, and service outage behavior is tested.
- Security, platform, and repository owners sign off before unattended mode.
