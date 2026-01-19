#!/bin/bash
# =============================================================================
# Custom Verification Preset Template
# =============================================================================
# Copy this file and customize for your project.
# Then set: preset: "my-custom" in ralph.yaml
#
# VERIFY_COMMANDS is an array of commands to run in order.
# All must pass for verification to succeed.
#
# QUICK_VERIFY is a single command for fast verification checks.
# =============================================================================

VERIFY_COMMANDS=(
    # Add your verification commands here
    # Examples:
    # "npm run lint"
    # "npm run test"
    # "make build"
)

QUICK_VERIFY=""
# Example:
# QUICK_VERIFY="npm run typecheck"
