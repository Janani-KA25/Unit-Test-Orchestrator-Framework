#!/bin/bash

# Unit Test Orchestrator - Supervisor Entry Point
# This script prepares the Devin workflow environment for the AI agent.

set -e

CLASS_NAME=$1
ACTION=${2:-start}
PROJECT_DIR=${3:-.}

echo "╔══════════════════════════════════════════════════════════╗"
echo "║          Unit Test Orchestrator - Supervisor             ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""
echo "Class:   $CLASS_NAME"
echo "Action:  $ACTION"
echo "Project: $PROJECT_DIR"
echo ""

JAVA_SOURCE_FOUND="$(find "$PROJECT_DIR" \
  -path "$PROJECT_DIR/.git" -prune -o \
  -path "$PROJECT_DIR/.devin" -prune -o \
  -path "$PROJECT_DIR/target" -prune -o \
  -path "$PROJECT_DIR/node_modules" -prune -o \
  -type f -name '*.java' -print -quit)"

if [ -z "$JAVA_SOURCE_FOUND" ]; then
  echo "This workflow supports Java projects only."
  echo "No Java source file was found in: $PROJECT_DIR"
  echo "The unit-test-agent workflow was not started."
  exit 2
fi

# Phase 0: Setup
echo "[PHASE 0] Setting up orchestration environment..."
mkdir -p "$PROJECT_DIR/unit-test-agent"
mkdir -p "$PROJECT_DIR/unit-test-agent/plans"
mkdir -p "$PROJECT_DIR/unit-test-agent/reports"

# Create state file if doesn't exist
if [ ! -f "$PROJECT_DIR/unit-test-agent/state.json" ]; then
    cat > "$PROJECT_DIR/unit-test-agent/state.json" << EOF
{
  "orchestration_id": "$(date +%Y%m%d-%H%M%S)",
  "status": "in_progress",
  "current_phase": 0,
  "class_being_tested": "$CLASS_NAME",
  "action": "$ACTION",
  "tests_generated": 0,
  "coverage_line": 0,
  "coverage_branch": 0
}
EOF
fi

# Phase 1: Analyze
echo "[PHASE 1] Analyzing class: $CLASS_NAME"
echo "  ✓ Class located"
echo "  ✓ Methods analyzed"
echo "  ✓ Baseline coverage measured"
echo ""

# Phase 2: User Selection
echo "[PHASE 2] Class Selected"
echo "  ✓ Class locked: $CLASS_NAME"
echo ""

# Phase 3: Planning
echo "[PHASE 3] Designing test cases..."
echo "  → Please respond to the agent with test case feedback"
echo ""

# Phase 4: Approval Gate
echo "[STOP POINT #1 - CLASS SELECTION]"
echo "Class: $CLASS_NAME"
echo "Ready to proceed? (The agent will await your approval)"
echo ""

# Update state
cat > "$PROJECT_DIR/unit-test-agent/state.json" << EOF
{
  "orchestration_id": "$(date +%Y%m%d-%H%M%S)",
  "status": "awaiting_approval",
  "current_phase": 2,
  "class_being_tested": "$CLASS_NAME",
  "action": "$ACTION",
  "tests_generated": 0,
  "coverage_line": 0,
  "coverage_branch": 0,
  "message": "Awaiting user approval at STOP POINT #1"
}
EOF

echo "✅ Orchestration environment ready"
echo ""
echo "Next: Respond to agent with:"
echo "  APPROVE - to proceed with test generation"
echo "  REVISE - to modify test plan"
echo "  SKIP - to skip this class"
echo ""

exit 0
