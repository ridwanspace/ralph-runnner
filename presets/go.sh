#!/bin/bash
# =============================================================================
# Go Verification Preset
# =============================================================================

VERIFY_COMMANDS=(
    "gofumpt -l -w ."
    "golangci-lint run ./..."
    "go build ./..."
)

QUICK_VERIFY="go build ./..."
