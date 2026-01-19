# Ralph Runner 🚀

![Ralph Runner Banner](assets/banner.jpeg)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Claude Code](https://img.shields.io/badge/AI-Claude%20Code-blueviolet.svg)](https://claude.ai)

**Autonomous task execution for Claude Code with self-retry and learning.**

Ralph Runner automates development tasks by orchestrating Claude Code sessions, handling verification retries internally, and learning from mistakes to avoid repeating them.

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| **Self-Retry Loop** | Claude handles verification internally (up to 3 attempts) |
| **Learning System** | Captures error→fix patterns and injects into future tasks |
| **Plan Sync** | Auto-marks acceptance criteria in plan documents |
| **Progress Tracking** | JSON-based task state with resume capability |
| **Multi-Language** | Presets for Go, Python, TypeScript, Rust (extensible) |
---

## 🤔 Why Ralph Runner?

### The Problem

Without automation, AI-assisted development is tedious:

```mermaid
flowchart LR
    A[Write Prompt] --> B[Wait for Claude]
    B --> C[Check Output]
    C --> D[Fix Errors]
    D --> E[Run Again]
    E --> F[Commit Manually]
    F --> G[Next Task...]
    G --> A
```

**Pain points:**
- 🔁 Repetitive manual sessions
- 🧠 No memory between runs  
- 🐛 Same mistakes repeated
- 📋 No progress tracking
- ⏱️ Context switching overhead

### The Solution

Ralph Runner automates the entire loop:

```bash
ralph run phase1  # That's it!
```

---

## 📊 Comparison

| Feature | Ralph-Wiggum | frankbria | **Ralph Runner** |
|---------|:------------:|:---------:|:----------------:|
| Multi-Phase Tasks | ❌ | ❌ | ✅ |
| Task Dependencies | ❌ | ❌ | ✅ |
| Learning System | ❌ | Limited | ✅ Full |
| Language Presets | ❌ | ❌ | ✅ 4 built-in |
| Plan Sync | ❌ | ❌ | ✅ |
| Auto-Commit | ❌ | ❌ | ✅ |
| Rate Limiting | ❌ | ✅ | ✅ |
| Circuit Breaker | ❌ | ✅ | ✅ |

👉 See [full comparison](docs/COMPARISON.md)

---

## 🎯 How It Works

### High-Level Workflow

```mermaid
flowchart LR
    A[📋 Tasks JSON] --> B[🤖 Claude Code]
    B --> C{✅ Verify}
    C -->|Pass| D[📝 Update Status]
    C -->|Fail| E[🔄 Self-Retry]
    E --> B
    D --> F[💾 Git Commit]
    F --> G[📚 Capture Learning]
    G --> A
```

### Task Execution Flow

```mermaid
sequenceDiagram
    participant R as Ralph Shell
    participant C as Claude Code
    participant V as Verification

    R->>R: Load pending task
    R->>C: Send prompt + learnings
    loop Self-Retry (max 3)
        C->>C: Implement
        C->>V: Verify
        alt Pass
            C-->>R: TASK_COMPLETED
        else Fail
            C->>C: Fix errors
        end
    end
    R->>R: Commit + Learn
```

---

## 🚀 Quick Start

```bash
# Install
curl -fsSL https://raw.githubusercontent.com/ridwanspace/ralph-runnner/main/install.sh | bash

# Initialize
cd your-project
ralph init --skip-scan --language go

# Run
ralph run phase1
```

👉 See [Getting Started Guide](docs/GETTING_STARTED.md)

---

## 📁 Project Structure

After `ralph init`:

```
.ralph/
├── ralph.yaml        # Configuration
├── tasks.json        # Task definitions
├── prompts/
│   └── base-prompt.md
├── learnings/        # Error patterns
└── logs/
```

---

## 🛠️ Commands

| Command | Description |
|---------|-------------|
| `ralph init` | Initialize project |
| `ralph run <phase>` | Run tasks |
| `ralph status` | Show progress |
| `ralph reset <phase> <id>` | Reset task |
| `ralph learn --stats` | Learning stats |

---

## ❓ FAQ

<details>
<summary><strong>How is this different from the official Ralph Wiggum plugin?</strong></summary>

Ralph-Wiggum is a Claude Code *plugin* for single-task loops. Ralph Runner is an *external orchestrator* that manages multi-phase projects with dependencies, learning, and auto-commits.

</details>

<details>
<summary><strong>How much does it cost?</strong></summary>

Ralph Runner uses Claude Code, which requires a Claude API or subscription. Costs depend on usage. The built-in rate limiter helps prevent unexpected charges.

</details>

<details>
<summary><strong>Can I use it with other AI models?</strong></summary>

Currently, Ralph Runner only supports Claude Code. Support for other backends is on the roadmap.

</details>

<details>
<summary><strong>What happens if Claude gets stuck?</strong></summary>

The circuit breaker detects stuck loops (3 consecutive failures or no progress) and stops execution, preventing runaway API costs.

</details>

<details>
<summary><strong>Can I run it in CI/CD?</strong></summary>

Yes! See the [Advanced Guide](docs/ADVANCED.md) for GitHub Actions examples.

</details>

---

## 🗺️ Roadmap

| Feature | Status |
|---------|:------:|
| Multi-phase tasks | ✅ Done |
| Learning system | ✅ Done |
| Language presets | ✅ Done |
| Rate limiting | ✅ Done |
| Circuit breaker | ✅ Done |
| Live monitoring dashboard | 📋 Planned |
| Task generation from MD | 📋 Planned |
| OpenAI/local LLM support | 💭 Future |
| Web UI | 💭 Future |

---

## 📚 Documentation

| Doc | Description |
|-----|-------------|
| [Getting Started](docs/GETTING_STARTED.md) | First-time setup |
| [Comparison](docs/COMPARISON.md) | vs alternatives |
| [Advanced](docs/ADVANCED.md) | Power user guide |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Common issues |
| [Contributing](docs/CONTRIBUTING.md) | How to help |

---

## 📖 Requirements

- **Bash** 4.0+
- **jq** for JSON processing
- **Claude Code** CLI
- **Git** for auto-commit

---

## 🤝 Contributing

```mermaid
gitGraph
    commit id: "Fork"
    branch feature
    commit id: "Implement"
    commit id: "Test"
    checkout main
    merge feature id: "Merged!"
```

See [CONTRIBUTING.md](docs/CONTRIBUTING.md)

---

## 📄 License

MIT License - see [LICENSE](LICENSE)

---

## 🙏 Credits

- Original concept: [Geoffrey Huntley](https://ghuntley.com/ralph/)
- Ralph Wiggum plugin: Anthropic
- Inspiration: [frankbria/ralph-claude-code](https://github.com/frankbria/ralph-claude-code)

Built with ❤️ for the Claude Code community.
