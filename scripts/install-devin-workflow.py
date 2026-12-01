#!/usr/bin/env python3
"""Install the Devin unit-test workflow into a target repository."""

from __future__ import annotations

import argparse
import shutil
from pathlib import Path


def install(target: Path) -> Path:
    repository_root = Path(__file__).resolve().parent.parent
    framework_directory = repository_root / "framework"
    target_directory = target.expanduser().resolve()

    if not target_directory.is_dir():
        raise FileNotFoundError(f"Target directory does not exist: {target_directory}")

    if not framework_directory.is_dir():
        raise FileNotFoundError(f"Framework directory does not exist: {framework_directory}")

    devin_directory = target_directory / ".devin"
    devin_directory.mkdir(parents=True, exist_ok=True)

    for source in framework_directory.iterdir():
        destination = devin_directory / source.name
        if source.is_dir():
            shutil.copytree(source, destination, dirs_exist_ok=True)
        else:
            shutil.copy2(source, destination)

    return devin_directory


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Install the unit-test-agent workflow into a repository."
    )
    parser.add_argument(
        "target",
        nargs="?",
        default=".",
        help="Target repository path; defaults to the current directory.",
    )
    args = parser.parse_args()

    try:
        devin_directory = install(Path(args.target))
    except (FileNotFoundError, OSError) as error:
        parser.error(str(error))

    print(f"Installed unit-test-agent workflow into: {devin_directory}")
    print("Run /unit-test-agent in Devin for a Java repository.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
