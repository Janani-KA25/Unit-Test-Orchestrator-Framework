#!/bin/bash

# Install the agent workflow package into a Devin repository.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_DIR="$(cd "$SCRIPT_DIR/../framework" && pwd)"
TARGET_DIR="$(cd "${1:-.}" && pwd)"
DEVIN_DIR="$TARGET_DIR/.devin"

mkdir -p "$DEVIN_DIR"
cp -R "$FRAMEWORK_DIR/." "$DEVIN_DIR/"

echo "Installed unit-test-agent workflow into: $DEVIN_DIR"
echo "Run /unit-test-agent in Devin for a Java repository."
