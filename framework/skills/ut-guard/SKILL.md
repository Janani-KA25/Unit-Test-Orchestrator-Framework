---
name: ut-guard
description: Run deterministic safety, approval, test-result, coverage, and audit checks.
triggers: ["user"]
---

# Unit-Test Guard

Use `UtGuard.java` for deterministic workflow checks. Read `USAGE.md` in this
folder for the supported commands, required arguments, exit codes, and output
formats.

Run the utility from the repository root with JDK 11 or newer:

```bash
java .devin/skills/ut-guard/UtGuard.java <command> [options]
```

Do not modify production code, weaken a test assertion, or bypass a failed
guard result. Report the command output and exit code to the supervisor.
