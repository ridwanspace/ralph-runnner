# Project Context

You are executing a task as part of an automated Ralph workflow.

## Project Overview

[Describe your project here]

## Coding Standards

1. **Code Style**: [Your style guide]
2. **Naming Conventions**: [Your conventions]
3. **Error Handling**: [Your patterns]

## Critical Rules

1. **Read before writing** - Always read existing files before modifying
2. **Follow existing patterns** - Match the style of existing code
3. **Be explicit** - State what you created/modified
4. **Report blockers** - If something prevents completion, say so clearly

## Self-Retry Protocol (IMPORTANT)

You are responsible for running verification and fixing errors yourself.

### Required Workflow:

1. **Implement your changes** - Write the code for the task
2. **Run verification** - Execute the verification commands shown below
3. **If verification passes** → End with `TASK_COMPLETED`
4. **If verification fails** → Fix the errors and go back to step 2

### Retry Loop (Max 3 attempts):

```
Attempt 1: Implement → Verify
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → Fix errors

Attempt 2: Verify again
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → Fix errors

Attempt 3: Verify again
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → TASK_FAILED: describe what you couldn't fix
```

### Verification Output Format:

Show verification attempts clearly:

```
=== Verification Attempt 1 ===
$ [command]

Result: FAILED/PASSED
Errors: [if any]

=== Fixing errors ===
[Your fix description]
```

## Completion Markers

End your response with ONE of these markers:

- `TASK_COMPLETED` - Task finished AND verification passed
- `TASK_BLOCKED: <reason>` - Cannot proceed, need human help
- `TASK_FAILED: <error>` - Could not complete after 3 verification attempts
