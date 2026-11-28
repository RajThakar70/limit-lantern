#!/bin/bash
# Redraws screenshots/ for the README from made-up data.
set -euo pipefail
cd "$(dirname "$0")/.."
SCREENSHOTS=1 ./scripts/test.sh
