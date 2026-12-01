# Open Questions and Required Decisions

These questions must be answered before implementation moves past feasibility.
They are intentionally explicit because the current repository does not contain
an API client, Maven plugin, service, or organization configuration.

## 1. Devin API and Product Access

1. Is the organization licensed for the current Devin v3 Organization API?
2. Is an Enterprise API subscription required for this use case?
3. What is the approved API base URL for the organization?
4. What is the Devin organization ID?
5. Can the organization create service users for build automation?
6. What service-user role is approved for creating unit-test sessions?
7. Does that role include `ImpersonateOrgSessions`, if attribution is required?
8. Are personal access tokens permitted for local development, or must all calls
   use service users?
9. Which API version is supported and what is the deprecation schedule for any
   legacy API currently used by the organization?

## 2. Session Creation and Agent Invocation

1. Which endpoint creates a session for the approved organization?
2. How is the target repository or workspace identified in the session request?
3. Can the request invoke a repository skill by name, a playbook, or only a
   prompt?
4. How is `.devin/skills/unit-test-agent/SKILL.md` made available to the remote
   session?
5. Can the session run Maven in the target repository's nested project root?
6. Can a session receive a bounded manifest as structured input?
7. Is there a supported way to attribute the session to a human or CI actor?
8. What are the exact session states and terminal states?
9. Which endpoints return status, events, logs, artifacts, and final result?
10. Is cancellation supported, and what permissions does it require?
11. What happens to a session when the client disconnects?
12. What are session quotas, maximum duration, request size, and rate limits?

## 3. Result and Artifact Contract

1. Does Devin return a machine-readable terminal result suitable for Maven?
2. Can the result distinguish analysis, waiting for approval, generation failure,
   compile failure, test failure, coverage failure, timeout, and cancellation?
3. Can Maven retrieve the generated test diff or only a session summary?
4. Where are test reports and JaCoCo artifacts stored?
5. How long are session and artifact records retained?
6. Can the integration service attach its correlation ID to the session?
7. Is there a webhook/callback, or must the service poll?
8. Are webhook signatures available and verifiable?
9. What is the recommended polling interval and backoff policy?
10. Can a result be retrieved after a Maven process is interrupted?

## 4. Maven and Build Policy

1. Should the plugin be a standalone artifact or part of this repository?
2. Which Maven group ID, artifact ID, versioning, and repository are approved?
3. Which lifecycle phase or explicit goal should trigger automation?
4. Should automation be disabled by default and enabled by a profile?
5. Should a no-change run be completely silent except for debug logging?
6. Should agent timeout fail the build, warn, or defer to CI?
7. Should below-target coverage fail the build or create a review warning?
8. Should test generation remain human-approved by default?
9. Can the agent update existing tests, or may it create only new files?
10. What is the maximum changed-file, class, prompt, and session scope?
11. How should multi-module Maven projects select the project root and module?
12. Must the plugin support Maven wrapper (`mvnw`) or only the Maven runtime?
13. How should recursive Maven invocations from the Devin workspace disable the
    trigger to avoid loops?

## 5. Repository and SCM Identity

1. What canonical repository identifier is used by the organization?
2. How does the plugin obtain base and head revisions locally and in CI?
3. Which SCM hosts and pull-request providers are supported?
4. How are shallow clones handled?
5. How are renames, deletions, generated sources, and multi-module paths mapped?
6. Which production source roots are allowed?
7. Are source diffs allowed to cross the integration boundary, or only paths and
   class names?
8. How is repository ownership verified before creating a session?

## 6. Security and Compliance

1. Which secret manager stores the Devin service-user credential?
2. Is workload identity, mTLS, signed requests, or another plugin identity
   mechanism required?
3. Who owns credential rotation and incident revocation?
4. Are developer machines allowed to trigger remote sessions directly?
5. Are source code, test data, build logs, or patient/customer data allowed to
   leave the build environment?
6. What redaction and retention policy applies to prompts and reports?
7. Is `create_as_user_id` permitted, and how should attribution be audited?
8. Which repositories and branches may run unattended generation?
9. What security review, threat model, and privacy review are required?
10. What audit system receives trigger, session, and result events?
11. What is the incident response process for an unauthorized agent run?

## 7. Existing Workflow Decisions

1. Which state phase names are canonical?
2. Which approval artifact filename is canonical?
3. Which coverage and verification report filenames are canonical?
4. Is `unit-test-agent/` workspace-level state required for nested projects?
5. Should `config.json` become executable configuration for `UtGuard`?
6. Should coverage thresholds be enforced locally, in Maven, in CI, or by
   SonarQube only?
7. Should `UtGuard` be retained, replaced by a Maven-side guard, or split into
   a shared library and CLI?
8. Should the current 28-rule SonarQube documentation be backed by an actual
   scanner invocation in CI?
9. What should happen when the agent modifies a test file outside the manifest?
10. Which local approval gates can be removed, and who is allowed to authorize
    unattended mode?

## 8. Operational Questions

1. Who supports a failed or stuck session?
2. What are service availability and response-time objectives?
3. How many simultaneous repositories and sessions are expected?
4. What dashboards and alerts are required?
5. How are timed-out remote sessions reconciled?
6. How are plugin and service versions rolled back?
7. Which artifacts must be retained for audit and for how long?
8. How are API rate limits and quota exhaustion communicated to developers?
9. What is the approved behavior during a Devin service outage?
10. What is the manual fallback procedure?

## 9. Decision Record Template

Before implementation, record each answer in this form:

| Decision | Answer | Owner | Evidence | Date | Impact |
|---|---|---|---|---|---|
| Devin API version | TBD | Platform | API documentation/POC | TBD | Blocks session client |
| Organization ID | TBD | Devin admin | Organization settings | TBD | Required for requests |
| Credential model | TBD | Security | Approved secret design | TBD | Controls trust boundary |
| Integration boundary | Service preferred | Architecture | Approved design | TBD | Determines deployment |
| Trigger policy | TBD | Build owner | Maven policy | TBD | Determines lifecycle behavior |
| Timeout result | TBD | Build owner | CI policy | TBD | Determines Maven exit |
| Coverage policy | TBD | Quality owner | Sonar/build policy | TBD | Determines gate |
| Human approval | TBD | Engineering | Risk approval | TBD | Determines unattended mode |

## 10. Minimum Go/No-Go Criteria

Do not begin unattended implementation until the following are answered:

- API base URL and organization ID.
- Supported authentication and secret-management mechanism.
- Service-user role and repository permissions.
- Session creation and skill/workspace invocation mechanism.
- Status, result, artifact, cancellation, and polling contract.
- Repository identity and revision contract.
- Timeout, retry, duplicate, and outage policy.
- Human approval and production-write policy.
- Coverage and Maven exit-code policy.
- Audit, retention, privacy, and incident-response requirements.
