# Getting Started with Ralph Runner

A beginner-friendly guide to autonomous task execution with Claude Code.

---

## What is Ralph Runner?

Ralph Runner automates repetitive development tasks by:
1. **Breaking work into tasks** - Define what needs to be done
2. **Running Claude Code** - AI implements each task
3. **Self-correcting** - Claude fixes errors and retries
4. **Learning** - Mistakes are captured to avoid repeating them

```mermaid
flowchart LR
    A[Define Tasks] --> B[Run Ralph]
    B --> C[Claude Implements]
    C --> D[Auto-Verify]
    D --> E[Done!]
```

---

## Prerequisites

Before starting, ensure you have:

| Requirement | Check Command | Install |
|-------------|---------------|---------|
| Bash 4.0+ | `bash --version` | Pre-installed on most systems |
| jq | `jq --version` | `sudo apt install jq` or `brew install jq` |
| Claude Code | `claude --version` | `npm install -g @anthropic-ai/claude-code` |
| Git | `git --version` | Pre-installed on most systems |

---

## Installation

```bash
# One-line install
curl -fsSL https://raw.githubusercontent.com/ridwanspace/ralph-runnner/main/install.sh | bash

# Add to your PATH (if prompted)
export PATH="$HOME/.local/bin:$PATH"

# Verify installation
ralph --version
```

---

## Your First Project

### Step 1: Initialize

```bash
cd your-project
ralph init --skip-scan --language go
```

This creates:
```
.ralph/
├── ralph.yaml        # Configuration
├── tasks.json        # Your tasks
└── prompts/
    └── base-prompt.md  # Context for Claude
```

### Step 2: Define a Task

Edit `.ralph/tasks.json`:

```json
{
  "phases": [{
    "id": "phase1",
    "name": "Setup",
    "categories": [{
      "id": "1",
      "name": "Core",
      "tasks": [{
        "id": "1.1",
        "title": "Create Hello World",
        "description": "Create a main.go file that prints 'Hello, World!'",
        "status": "pending",
        "depends_on": []
      }]
    }]
  }]
}
```

### Step 3: Run!

```bash
ralph run phase1 --task 1.1
```

Watch as Claude:
1. Reads your task
2. Implements the code
3. Runs verification
4. Commits the changes

### Step 4: Check Status

```bash
ralph status
```

```
Phase: phase1
  Total: 1 / Completed: 1 / Pending: 0
  Progress: [██████████████████████████████] 100%
```

---

## Understanding the Workflow

```mermaid
sequenceDiagram
    participant You
    participant Ralph
    participant Claude
    participant Git

    You->>Ralph: ralph run phase1
    Ralph->>Ralph: Load pending tasks
    loop Each Task
        Ralph->>Claude: Send prompt
        Claude->>Claude: Implement + Verify
        Claude->>Ralph: TASK_COMPLETED
        Ralph->>Git: Commit changes
    end
    Ralph->>You: Phase complete!
```

---

## Key Concepts

### Tasks
- Defined in JSON with id, title, description
- Can have dependencies on other tasks
- Status: pending → completed (or failed)

### Phases
- Group related tasks together
- Run all at once or selectively

### Verification
- Claude runs linting and build commands
- Retries up to 3 times on failure
- Only marks complete when verification passes

### Learning
- Errors are captured automatically
- Injected into future prompts
- Claude avoids repeating mistakes

---

## Common First-Time Issues

### "Claude command not found"

```bash
npm install -g @anthropic-ai/claude-code
```

### "jq command not found"

```bash
# Linux
sudo apt install jq

# macOS
brew install jq
```

### "Not in a Ralph project"

Make sure you're in a directory with `.ralph/ralph.yaml`:

```bash
ls .ralph/ralph.yaml
```

### Task keeps failing

1. Check the logs: `cat .ralph/logs/*.log | tail -50`
2. Reset the task: `ralph reset phase1 1.1`
3. Try again: `ralph run phase1 --task 1.1`

---

## Next Steps

- 📖 Read the [full documentation](README.md)
- 🔧 Learn about [custom presets](ADVANCED.md)
- 🐛 Check [troubleshooting](TROUBLESHOOTING.md)
- 🤝 See [how to contribute](CONTRIBUTING.md)

---

## Quick Reference

```bash
ralph init              # Initialize project
ralph run phase1        # Run all pending tasks
ralph run phase1 --task 1.1   # Run specific task
ralph status            # Check progress
ralph reset phase1 1.1  # Reset failed task
ralph learn --stats     # View learnings
```
