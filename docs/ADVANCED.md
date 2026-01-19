# Advanced Usage

Power-user guide for Ralph Runner.

---

## Custom Verification Presets

### Creating a Preset

Create `presets/mypreset.sh`:

```bash
#!/bin/bash
# My Custom Verification Preset

VERIFY_COMMANDS=(
    "npm run lint"
    "npm run typecheck"
    "npm run test"
    "npm run build"
)

QUICK_VERIFY="npm run typecheck"
```

### Using Your Preset

In `ralph.yaml`:

```yaml
verification:
  preset: "mypreset"  # Matches filename without .sh
```

### Preset Variables

| Variable | Description |
|----------|-------------|
| `VERIFY_COMMANDS` | Array of commands run in order |
| `QUICK_VERIFY` | Single fast check for unclear status |

---

## Writing Effective Prompts

### The Anatomy of a Good Base Prompt

```markdown
# Project Context
[Who/what/why - 2-3 sentences]

## Critical Rules
[Non-negotiable constraints]

## Coding Standards
[Style, naming, patterns]

## Self-Retry Protocol
[Already included in template]

## Completion Markers
[Already included in template]
```

### Tips for Better Results

1. **Be specific about file locations**
   ```markdown
   Create `internal/domain/user.go` (not just "create a user model")
   ```

2. **Define acceptance criteria**
   ```markdown
   Requirements:
   - [ ] User struct with ID, Email, Name
   - [ ] JSON and DB struct tags
   - [ ] Constructor function
   ```

3. **Reference existing patterns**
   ```markdown
   Follow the pattern in `internal/domain/organization.go`
   ```

4. **Include verification commands**
   ```markdown
   Verify with: go build ./... && go test ./...
   ```

---

## Learning System Deep Dive

### How It Works

```mermaid
flowchart TD
    A[Task Fails] --> B[Extract Error]
    B --> C[Normalize]
    C --> D[MD5 Hash]
    D --> E{Hash Exists?}
    E -->|No| F[Store in JSONL]
    E -->|Yes| G[Skip - Already Known]
    
    H[New Task] --> I[Load Last N]
    I --> J[Inject in Prompt]
    J --> K[Claude Sees Past Fixes]
```

### Learning Files

| File | Purpose |
|------|---------|
| `error-fixes.jsonl` | Error→fix pairs |
| `known-errors.txt` | Hash index for dedup |

### Learning Entry Format

```json
{
  "task": "1.3",
  "error": "undefined: uuid.UUID",
  "fix": "Added import \"github.com/google/uuid\"",
  "hash": "a1b2c3d4...",
  "timestamp": "2026-01-19T10:00:00Z"
}
```

### Tuning the Learning System

In `ralph.yaml`:

```yaml
learning:
  enabled: true
  inject_last: 10    # How many to inject (default: 10)
  dir: ".ralph/learnings"
```

---

## Task Dependencies

### Defining Dependencies

```json
{
  "id": "1.3",
  "title": "Create User Service",
  "depends_on": ["1.1", "1.2"]  // Must complete first
}
```

### Dependency Graph

```mermaid
graph TD
    A[1.1 User Model] --> C[1.3 User Service]
    B[1.2 User Repository] --> C
    C --> D[1.4 User Handler]
```

### How Dependencies Work

1. Ralph checks `depends_on` before running a task
2. If any dependency is not `completed`, task is skipped
3. Run again after dependencies complete

---

## Large Project Strategies

### Phase Structure

```
Phase 1: Domain Layer
  ├── Category 1: Core Entities
  ├── Category 2: Repositories
  └── Category 3: Services

Phase 2: API Layer
  ├── Category 1: Handlers
  ├── Category 2: Middleware
  └── Category 3: Routes

Phase 3: Testing
  ├── Category 1: Unit Tests
  └── Category 2: Integration Tests
```

### Recommended Task Size

| Too Small | Just Right | Too Large |
|-----------|------------|-----------|
| "Add import" | "Create User model" | "Build entire API" |
| "Fix typo" | "Implement CRUD repo" | "All domain models" |
| 1 line | 50-200 lines | 500+ lines |

### Running Large Projects

```bash
# Run one phase at a time
ralph run phase1
ralph run phase2
ralph run phase3

# Or specific categories
ralph run phase1 --category 1
ralph run phase1 --category 2

# With breaks between
ralph run phase1 --interactive
```

---

## Performance Tuning

### Configuration Options

```yaml
verification:
  max_retries: 3      # Claude's internal retries
  timeout: 300        # Seconds per verification

failure:
  mode: "retry"       # pause | skip | retry
  max_retries: 2      # Shell-level retries

commit:
  after_task: true    # Commit per task
```

### Speed vs Safety

| Setting | Speed | Safety |
|---------|:-----:|:------:|
| `max_retries: 1` | ⚡⚡⚡ | ⚠️ |
| `max_retries: 3` | ⚡⚡ | ✅ |
| `failure.mode: skip` | ⚡⚡⚡ | ⚠️ |
| `failure.mode: pause` | ⚡ | ✅✅ |

---

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Ralph Runner

on:
  push:
    branches: [main]

jobs:
  run-ralph:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Install Ralph Runner
        run: |
          curl -fsSL https://...install.sh | bash
          
      - name: Run tasks
        env:
          ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
        run: ralph run phase1 --dry-run
```

---

## Environment Variables

| Variable | Description |
|----------|-------------|
| `RALPH_DIR` | Override config directory |
| `ANTHROPIC_API_KEY` | Claude API key |
| `LOG_VERBOSE` | Enable debug logs |
