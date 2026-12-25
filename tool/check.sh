#!/usr/bin/env bash
# Runs all checks before a commit: formatting, static analysis and tests.
set -euo pipefail
cd "$(dirname "$0")/.."

dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
