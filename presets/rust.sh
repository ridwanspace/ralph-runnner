#!/bin/bash
# =============================================================================
# Rust Verification Preset
# =============================================================================

VERIFY_COMMANDS=(
    "cargo fmt --check"
    "cargo clippy -- -D warnings"
    "cargo build"
)

QUICK_VERIFY="cargo check"
