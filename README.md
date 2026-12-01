# Unit Test Agent

An agent workflow for generating and verifying Java unit tests one production
class at a time. It runs in Devin from `.devin/` and uses one agent with
sequential skills, explicit approval gates, deterministic guard checks, and
resumable state.

## Install

From this repository, copy the workflow into a Java repository:

```bash
bash scripts/install-devin-workflow.sh /path/to/your-java-repository
```

The installer creates or updates:

```text
/path/to/your-java-repository/.devin/
```

The workflow rejects repositories with no Java source before creating run
state.

## Use in Devin

```text
/unit-test-agent                  Start a run and choose a class
/unit-test-agent ClassName        Start with a specific class
/unit-test-agent resume           Resume the latest run
/ut-status                        Show current workflow status
```

The workflow pauses for approval at three points:

1. Select the production class.
2. Approve the generated test plan.
3. Choose another class or finish.

Generated tests, plans, reports, state, and the append-only audit log are
stored under `unit-test-agent/` in the target repository.

## Workflow

```text
analyze -> plan -> approve -> generate -> verify -> report
```

The agent:

- analyzes the Java repository and selects one production class;
- creates a test plan and waits for approval;
- generates tests without modifying production code;
- runs guard checks and the repository's configured test commands;
- classifies failures and retries test fixes up to the configured limit;
- measures coverage when available and records the result.

## Customize

Edit the copied files in the target repository:

| File | Purpose |
| --- | --- |
| `.devin/rules/ut-guardrails.md` | Safety limits and forbidden changes |
| `.devin/rules/ut-test-conventions.md` | Test framework, naming, and style rules |
| `.devin/templates/config.json` | Coverage targets, retries, and class overrides |
| `.devin/templates/*.md` | Report and plan formats |
| `.devin/skills/*/SKILL.md` | Phase-specific agent instructions |
| `.devin/supervisor/SKILL.md` | Main orchestration behavior |

## Repository Layout

```text
unit-test-orchestrator/
├── README.md
├── framework/                 Runtime files copied into `.devin/`
│   ├── rules/
│   ├── skills/
│   ├── supervisor/
│   └── templates/
└── scripts/
    └── install-devin-workflow.sh
```

The `framework/` directory is the distributable workflow. The `scripts/`
directory contains the convenience installer.

## File Naming

- Use lowercase kebab-case for directories and Markdown or configuration files,
    for example `test-failure-triage`, `ut-guardrails.md`, and
    `sonarqube-integration.md`.
- Keep `SKILL.md` as the entrypoint name inside every Devin skill directory.
- Use standard root documentation names such as `README.md`.
- Use Java naming conventions for source files, such as `UtGuard.java` for the
    `UtGuard` class.
