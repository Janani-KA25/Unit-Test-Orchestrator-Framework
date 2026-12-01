# Unit Test Agent

An agent workflow for generating and verifying Java unit tests one production
class at a time. It runs in Devin from `.devin/` and uses one agent with
sequential skills, explicit approval gates, deterministic guard checks, and
resumable state.

## Install

From this repository, copy the workflow into a Java repository:

Use the cross-platform Python installer:

```bash
python scripts/install-devin-workflow.py /path/to/your-java-repository
```

Run that command from the `unit-test-orchestrator` repository. From another
directory, use the installer's full path:

Windows `cmd.exe`:

```cmd
python "C:\path\to\unit-test-orchestrator\scripts\install-devin-workflow.py" "C:\path\to\your-java-repository"
```

PowerShell:

```powershell
python "C:\path\to\unit-test-orchestrator\scripts\install-devin-workflow.py" `
    "C:\path\to\your-java-repository"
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
/unit-test-agent ClassName         Start with a specific class
/unit-test-agent resume            Resume the latest run
/ut-status                         Show current workflow status
```

Devin automatically discovers skills stored in `.devin/skills/` or
`.agents/skills/`. The command name comes from the `name` field in each
`SKILL.md`. Repository skills are available in that workspace; Personal Skills
are available across your Devin workspaces. You can also invoke a skill
directly with `@skills:unit-test-agent`.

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

## Detailed Documentation

See [docs/ORCHESTRATION_WORKFLOW.md](docs/ORCHESTRATION_WORKFLOW.md) for the
complete implementation-oriented reference. It documents the end-to-end
phases, Devin skills, guard commands, configuration and templates, artifact
flow, approval gates, Mermaid diagrams, failure recovery, and known boundaries
between documented instructions and currently executable behavior.

The planning set for a future automated Devin-Maven integration is under
`docs/devin-maven-integration/`. It includes the implementation roadmap, target
architecture, execution scenarios, feasibility analysis, security design, gap
analysis, and open organizational questions. These documents are analysis only;
they do not add a Maven plugin or change the current orchestration.

## Customize

Edit the copied files in the target repository:

| File | Purpose |
| --- | --- |
| `.devin/rules/ut-guardrails.md` | Safety limits and forbidden changes |
| `.devin/rules/ut-test-conventions.md` | Test framework, naming, and style rules |
| `.devin/templates/config.json` | Coverage targets, retries, and class overrides |
| `.devin/templates/*.md` | Report and plan formats |
| `.devin/skills/*/SKILL.md` | Phase-specific agent instructions |
| `.devin/skills/unit-test-agent/SKILL.md` | Main orchestration behavior |

## Repository Layout

```text
unit-test-orchestrator/
├── README.md
├── docs/                      Detailed orchestration documentation
│   └── ORCHESTRATION_WORKFLOW.md
├── framework/                 Runtime files copied into `.devin/`
│   ├── rules/
│   ├── skills/
│   └── templates/
└── scripts/
    ├── install-devin-workflow.py  Cross-platform installer
```

The `framework/` directory is the distributable workflow. The `scripts/`
directory contains the cross-platform installer.

## File Naming

- Use lowercase kebab-case for directories and Markdown or configuration files,
    for example `test-failure-triage`, `ut-guardrails.md`, and
    `sonarqube-integration.md`.
- Keep `SKILL.md` as the entrypoint name inside every Devin skill directory.
- Use standard root documentation names such as `README.md`.
- Use Java naming conventions for source files, such as `UtGuard.java` for the
    `UtGuard` class.
