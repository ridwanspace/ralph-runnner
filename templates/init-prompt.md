# Ralph Project Initialization

Analyze this project and generate Ralph configuration files.

## Your Tasks

### 1. Detect Project Type

Scan the project to identify:
- Primary programming language (Go, Python, TypeScript, Rust, etc.)
- Framework if applicable (React, Django, Gin, etc.)
- Build system (Make, npm, cargo, poetry, etc.)
- Test framework

### 2. Find Documentation

Look for:
- README files
- Plan documents (in plans/, docs/, or similar)
- PRD/spec documents
- Architecture documentation
- CONTRIBUTING guides
- Existing CLAUDE.md or similar AI context files

### 3. Analyze Structure

Identify:
- Source code directories
- Test directories
- Configuration files
- Key entry points

### 4. Generate Configuration

Create `.ralph/ralph.yaml` with:
- `project.name` - derived from package.json, go.mod, Cargo.toml, etc.
- `project.language` - detected primary language
- `verification.preset` - appropriate preset for the language
- Sensible defaults for other settings

### 5. Generate Base Prompt

Create `.ralph/prompts/base-prompt.md` with:
- Project overview and purpose
- Key coding conventions discovered
- Important patterns to follow
- Any multi-tenancy or security rules if applicable
- Reference to key files

### 6. Create Tasks Template

Create `.ralph/tasks.json` with:
- Empty template structure
- One placeholder phase and category
- Example task format

## Output Format

Create these files:
- `.ralph/ralph.yaml`
- `.ralph/prompts/base-prompt.md` 
- `.ralph/tasks.json`

## Completion

When all files are created, output:

TASK_COMPLETED
