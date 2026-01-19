# Contributing to Ralph Runner

Thank you for your interest in contributing! 🎉

---

## Quick Start

```bash
# Fork and clone
git clone https://github.com/ridwanspace/ralph-runnner.git
cd ralph-runner

# Make it executable
chmod +x ralph.sh lib/*.sh presets/*.sh

# Test your changes
./ralph.sh --help
./ralph.sh version
```

---

## Development Setup

### Requirements

- Bash 4.0+
- jq
- shellcheck (for linting)
- Claude Code (for integration testing)

### Installing Dev Dependencies

```bash
# Ubuntu/Debian
sudo apt install shellcheck

# macOS
brew install shellcheck
```

### Project Structure

```
ralph-runner/
├── ralph.sh          # CLI entry point
├── lib/
│   ├── core.sh       # Config, utilities
│   ├── logging.sh    # Terminal output
│   ├── tasks.sh      # JSON operations
│   ├── verify.sh     # Verification
│   ├── prompt.sh     # Prompt generation
│   ├── learning.sh   # Learning system
│   └── plan.sh       # Plan sync
├── presets/          # Language presets
├── templates/        # Init templates
├── examples/         # Example projects
└── docs/             # Documentation
```

---

## Code Style

### Shell Script Guidelines

```bash
# Use snake_case for functions
get_task_status() { ... }

# Use UPPERCASE for constants
VERIFY_TIMEOUT=300

# Quote variables
echo "$variable"  # Good
echo $variable    # Bad

# Use [[ ]] for conditionals
if [[ "$status" == "completed" ]]; then
    ...
fi

# Use local for function variables
my_function() {
    local my_var="value"
}
```

### Linting

```bash
# Run shellcheck on all scripts
shellcheck ralph.sh lib/*.sh presets/*.sh

# Auto-fix common issues
shellcheck -f diff ralph.sh | patch -p1
```

---

## Testing

### Manual Testing

```bash
# Test init
mkdir /tmp/test-project && cd /tmp/test-project
/path/to/ralph.sh init --skip-scan --language go

# Test status
/path/to/ralph.sh status

# Test dry-run
/path/to/ralph.sh run phase1 --dry-run

# Cleanup
rm -rf /tmp/test-project
```

### Example Project Testing

```bash
cd examples/go-project
../../ralph.sh status
../../ralph.sh run phase1 --dry-run
```

---

## Making Changes

### Adding a New Feature

1. Create a feature branch:
   ```bash
   git checkout -b feature/my-feature
   ```

2. Implement your changes

3. Test thoroughly

4. Update documentation if needed

5. Submit a pull request

### Adding a New Preset

Create `presets/mylanguage.sh`:

```bash
#!/bin/bash
# My Language Verification Preset

VERIFY_COMMANDS=(
    "my-linter check ."
    "my-build"
    "my-test"
)

QUICK_VERIFY="my-linter check ."
```

Then test:
```bash
shellcheck presets/mylanguage.sh
```

### Adding Documentation

- Use Mermaid for diagrams
- Keep explanations concise
- Include examples
- Update README if major feature

---

## Pull Request Process

### Before Submitting

- [ ] Code passes shellcheck
- [ ] Tested manually
- [ ] Documentation updated
- [ ] Commit messages are clear

### PR Template

```markdown
## Description
Brief description of changes

## Type
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation
- [ ] Other

## Testing
How did you test this?

## Checklist
- [ ] shellcheck passes
- [ ] Tested on Linux/macOS
- [ ] Docs updated
```

### Review Process

1. Maintainer reviews code
2. CI checks pass (if configured)
3. Changes requested or approved
4. Merged to main

---

## Commit Messages

Use conventional commits:

```
feat: add Python verification preset
fix: handle empty tasks.json
docs: update GETTING_STARTED guide
refactor: simplify config loading
test: add init command tests
```

---

## Release Process

1. Update version in `ralph.sh`
2. Update CHANGELOG.md
3. Create git tag: `git tag v1.0.1`
4. Push: `git push origin main --tags`

---

## Community

- **Questions?** Open a [Discussion](https://github.com/ridwanspace/ralph-runnner/discussions)
- **Bugs?** Open an [Issue](https://github.com/ridwanspace/ralph-runnner/issues)
- **Ideas?** Open a feature request

---

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
