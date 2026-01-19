# Ralph Runner vs Alternatives

A comparison of Ralph Runner with other autonomous Claude Code solutions.

---

## The Problem We Solve

```mermaid
flowchart TD
    subgraph "Without Ralph Runner"
        A[Task 1] --> B[Manual Claude Session]
        B --> C[Verify Manually]
        C --> D[Fix Errors]
        D --> E[Verify Again]
        E --> F[Commit Manually]
        F --> G[Task 2...]
        G --> H[Repeat Everything]
    end
```

**Pain points without automation:**
- ❌ Manual session management
- ❌ No memory between sessions
- ❌ Repeat same mistakes
- ❌ No progress tracking
- ❌ Manual commits

```mermaid
flowchart LR
    subgraph "With Ralph Runner"
        A[Define Tasks] --> B[ralph run]
        B --> C[✅ Auto everything]
    end
```

---

## Comparison Table

| Feature | Ralph-Wiggum | frankbria | **Ralph Runner** |
|---------|:------------:|:---------:|:----------------:|
| **Type** | Claude Plugin | Bash+tmux | Bash CLI |
| **Installation** | `/plugin install` | Git clone | One-line curl |
| **Multi-Phase Tasks** | ❌ | ❌ | ✅ |
| **Task Dependencies** | ❌ | ❌ | ✅ |
| **Learning System** | ❌ | Limited | ✅ Full |
| **Language Presets** | ❌ | ❌ | ✅ 4 built-in |
| **Plan Sync** | ❌ | ❌ | ✅ |
| **Auto-Commit** | ❌ | ❌ | ✅ |
| **Rate Limiting** | ❌ | ✅ | ⏳ Coming |
| **Circuit Breaker** | ❌ | ✅ | ⏳ Coming |
| **Live Monitoring** | ❌ | ✅ tmux | Logs |

### Legend
- ✅ Fully supported
- ⏳ Coming soon
- ❌ Not available

---

## Solution Deep Dive

### Ralph-Wiggum (Anthropic Official Plugin)

```bash
# Installation
/plugin install ralph-wiggum@claude-plugins-official

# Usage
/ralph-loop "Build a REST API" --max-iterations 30 --completion-promise "DONE"
```

**Pros:**
- Official Anthropic solution
- Works inside Claude Code
- Simple single-task focus

**Cons:**
- No project management
- No learning between sessions
- No language presets
- No git integration

**Best for:** Quick single-task iterations

---

### frankbria/ralph-claude-code

```bash
# Installation
git clone https://github.com/frankbria/ralph-claude-code.git
./install.sh

# Usage
ralph --monitor --calls 50 --timeout 30
```

**Pros:**
- Rate limiting (100 calls/hour)
- Circuit breaker for stuck loops
- tmux monitoring dashboard
- 5-hour API limit handling

**Cons:**
- Single project focus (PROMPT.md)
- No multi-phase tasks
- No dependency management
- No language presets

**Best for:** Long-running single-task automation with monitoring

---

### Ralph Runner (This Project)

```bash
# Installation
curl -fsSL https://...install.sh | bash

# Usage
ralph init
ralph run phase1
```

**Pros:**
- Multi-phase project management
- Task dependencies
- Persistent learning system
- 4 language presets (Go, Python, TS, Rust)
- Plan document sync
- Auto git commits
- Cross-platform bash

**Cons:**
- Rate limiting coming soon
- Circuit breaker coming soon
- No live dashboard yet

**Best for:** Complex multi-phase projects with many tasks

---

## When to Use What

```mermaid
flowchart TD
    A{What do you need?} --> B{Single task?}
    B -->|Yes| C{Need monitoring?}
    C -->|Yes| D[frankbria/ralph-claude-code]
    C -->|No| E[Ralph-Wiggum Plugin]
    B -->|No| F{Multiple phases?}
    F -->|Yes| G[Ralph Runner ✓]
    F -->|No| H{Need learning?}
    H -->|Yes| G
    H -->|No| E
```

### Use Ralph-Wiggum When:
- You want official Anthropic support
- You have a single, well-defined task
- You don't need progress tracking

### Use frankbria When:
- You need rate limiting
- You want live monitoring
- You're running overnight automations

### Use Ralph Runner When:
- You have a complex project with phases
- Tasks have dependencies
- You want to learn from errors
- You need language-specific verification
- You want auto git commits
- You're managing a team/open-source project

---

## Migration Guides

### From Ralph-Wiggum

1. Install Ralph Runner
2. Create `.ralph/tasks.json` from your prompt
3. Run `ralph init --skip-scan`
4. Use `ralph run phase1`

### From frankbria

1. Install Ralph Runner
2. Convert `PROMPT.md` to `base-prompt.md`
3. Convert `@fix_plan.md` to `tasks.json`
4. Run `ralph run phase1`

---

## Feature Roadmap

| Feature | Status |
|---------|--------|
| Rate limiting | 🔜 Next release |
| Circuit breaker | 🔜 Next release |
| Live monitoring | 📋 Planned |
| Task generation from MD | 📋 Planned |
| Web dashboard | 💭 Future |
