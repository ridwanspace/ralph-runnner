#!/bin/bash
# =============================================================================
# TypeScript Verification Preset
# =============================================================================

VERIFY_COMMANDS=(
    "npm run lint"
    "npm run typecheck"
    "npm run build"
)

QUICK_VERIFY="npm run typecheck"
