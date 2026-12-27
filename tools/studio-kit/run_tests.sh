#!/usr/bin/env bash
# Offline tests: Luau maths and checks against a fake Studio, the driver against a fake MCP server, the hooks. Needs lune, python3, Pillow.
set -euo pipefail
cd "$(dirname "$0")"
lune run tests/test_frame.luau
lune run tests/test_gui_checks.luau
python3 -W ignore -m unittest tests.test_ops tests.test_shots tests.test_hooks
