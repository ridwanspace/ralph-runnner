# Troubleshooting Guide

Common issues and solutions for Ralph Runner.

---

## Quick Diagnostics

```bash
# Check Ralph version
ralph --version

# Check dependencies
command -v jq && echo "jq: OK" || echo "jq: MISSING"
command -v claude && echo "claude: OK" || echo "claude: MISSING"
command -v git && echo "git: OK" || echo "git: MISSING"

# Check project setup
ls .ralph/ralph.yaml && echo "Config: OK" || echo "Config: MISSING"

# View recent logs
cat .ralph/logs/*.log | tail -50
```

---

## Common Issues

### Installation Issues

#### "ralph: command not found"

**Cause:** Ralph not in PATH

**Solution:**
```bash
# Add to ~/.bashrc or ~/.zshrc
export PATH="$HOME/.local/bin:$PATH"

# Then reload
source ~/.bashrc
```

#### "jq: command not found"

**Solution:**
```bash
# Ubuntu/Debian
sudo apt install jq

# macOS
brew install jq

# Fedora
sudo dnf install jq
```

#### "claude: command not found"

**Solution:**
```bash
npm install -g @anthropic-ai/claude-code
```

---

### Initialization Issues

#### "Not in a Ralph project"

**Cause:** Missing `.ralph` directory

**Solution:**
```bash
ralph init --skip-scan
```

#### "Config file not found"

**Cause:** Corrupted or missing `ralph.yaml`

**Solution:**
```bash
# Reset configuration
rm -rf .ralph
ralph init --skip-scan --language go
```

---

### Execution Issues

#### Task keeps failing

**Diagnosis:**
```bash
# Check the error
ralph status phase1

# View logs
cat .ralph/logs/phase1_*.log | tail -100

# Check task status
jq '.phases[].categories[].tasks[]' .ralph/tasks.json
```

**Solutions:**

1. **Reset and retry:**
   ```bash
   ralph reset phase1 1.1
   ralph run phase1 --task 1.1
   ```

2. **Simplify the task:**
   Edit `.ralph/tasks.json` to break into smaller pieces

3. **Add more context:**
   Edit `.ralph/prompts/base-prompt.md` with clearer instructions

#### "Claude exits without completing"

**Cause:** Verification too strict or task too complex

**Solutions:**
1. Check verification commands work manually:
   ```bash
   go build ./...
   golangci-lint run ./...
   ```

2. Simplify verification in `ralph.yaml`:
   ```yaml
   verification:
     preset: "custom"
     custom_commands:
       - "go build ./..."  # Start simple
   ```

#### "No pending tasks to run"

**Cause:** All tasks already completed

**Solution:**
```bash
# Check status
ralph status

# If you want to re-run a task
ralph reset phase1 1.1
```

---

### Verification Issues

#### Verification always fails

**Diagnosis:**
```bash
# Run verification manually
cd your-project
gofumpt -l -w .
golangci-lint run ./...
go build ./...
```

**Common Fixes:**

1. **Missing dependencies:**
   ```bash
   go mod tidy
   ```

2. **Wrong Go version:**
   ```bash
   go version  # Check it matches go.mod
   ```

3. **Lint config issues:**
   Create `.golangci.yml` with relaxed rules

#### "timeout: command not found"

**Solution:**
```bash
# Ubuntu/Debian
sudo apt install coreutils

# macOS
brew install coreutils
```

---

### Learning System Issues

#### "Learnings not being captured"

**Cause:** jq not available or permissions

**Solution:**
```bash
# Ensure jq is installed
jq --version

# Check directory exists
mkdir -p .ralph/learnings
touch .ralph/learnings/error-fixes.jsonl
```

#### "Too many learnings slowing down"

**Solution:**
```bash
ralph learn --cleanup 50  # Keep only last 50
```

---

### Git Issues

#### "Commit failed"

**Cause:** Git not configured or dirty state

**Solutions:**

1. **Configure git:**
   ```bash
   git config user.name "Your Name"
   git config user.email "you@example.com"
   ```

2. **Check for conflicts:**
   ```bash
   git status
   git stash  # If needed
   ```

3. **Disable auto-commit:**
   In `ralph.yaml`:
   ```yaml
   commit:
     enabled: false
   ```

---

## Debugging Commands

```bash
# View task JSON structure
jq '.' .ralph/tasks.json

# View specific task
jq '.phases[].categories[].tasks[] | select(.id == "1.1")' .ralph/tasks.json

# View recent learnings
tail -10 .ralph/learnings/error-fixes.jsonl | jq '.'

# View full execution log
cat .ralph/logs/*.log

# Enable verbose mode
LOG_VERBOSE=true ralph run phase1 --task 1.1
```

---

## Error Messages Reference

| Error | Meaning | Fix |
|-------|---------|-----|
| `Not in a Ralph project` | No `.ralph` dir | `ralph init` |
| `Config file not found` | Missing yaml | `ralph init --skip-scan` |
| `No pending tasks` | All complete | `ralph reset` if needed |
| `Task blocked by dependency` | Deps incomplete | Run deps first |
| `Verification failed` | Lint/build error | Check logs, fix manually |
| `Max retries exceeded` | Claude couldn't fix | Simplify task |

---

## Getting Help

1. **Check the docs:** [README.md](../README.md)
2. **Search issues:** [GitHub Issues](https://github.com/ridwanspace/ralph-runnner/issues)
3. **Ask community:** [Discussions](https://github.com/ridwanspace/ralph-runnner/discussions)

### Reporting Bugs

Include:
- Ralph version: `ralph --version`
- OS: `uname -a`
- Error message (full)
- Relevant `tasks.json` entry
- Relevant log snippet
