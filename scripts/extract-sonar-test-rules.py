#!/usr/bin/env python3
"""Extract concise SonarQube test-rule guardrails from exported JSON."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


def format_guardrails(data: dict[str, Any]) -> str:
    rules = data.get("rules", [])
    if not isinstance(rules, list):
        raise ValueError("The JSON field 'rules' must be an array.")

    lines = ["### Active SonarQube Unit Test Guardrails:"]
    for rule in rules:
        if not isinstance(rule, dict):
            continue
        key = rule.get("key", "unknown")
        name = rule.get("name", "Unnamed rule")
        severity = rule.get("severity", "UNKNOWN")
        tags = []
        for field in ("sysTags", "tags"):
            values = rule.get(field, [])
            if isinstance(values, list):
                tags.extend(str(value) for value in values if value)
        tags = list(dict.fromkeys(tags))
        tag_text = f"; Tags: {', '.join(tags)}" if tags else ""
        lines.append(f"- **[{key}] {name}** (Severity: {severity}{tag_text})")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Extract concise SonarQube unit-test rules from exported JSON."
    )
    parser.add_argument("input", type=Path, help="SonarQube exported JSON file")
    parser.add_argument("-o", "--output", type=Path, help="Optional output text file")
    args = parser.parse_args()

    try:
        with args.input.open("r", encoding="utf-8") as source:
            data = json.load(source)
        if not isinstance(data, dict):
            raise ValueError("The top-level JSON value must be an object.")
        result = format_guardrails(data)
        if args.output:
            args.output.write_text(result + "\n", encoding="utf-8")
        else:
            print(result)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
