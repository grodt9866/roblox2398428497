#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
stylua --check src tests
selene src tests
lune run tests/run
