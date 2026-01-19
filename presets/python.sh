#!/bin/bash
# =============================================================================
# Python Verification Preset
# =============================================================================

VERIFY_COMMANDS=(
    "ruff check --fix ."
    "mypy ."
    "pytest"
)

QUICK_VERIFY="python -m py_compile *.py"
