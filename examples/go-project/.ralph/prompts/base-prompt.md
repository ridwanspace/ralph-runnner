# Go Project Context

You are working on a Go backend project.

## Project Standards

### Code Style
- Use `gofumpt` for formatting
- Follow `golangci-lint` rules
- Keep functions small and focused

### Naming Conventions
- Files: snake_case (user_repository.go)
- Types: PascalCase (UserRepository)
- Variables: camelCase (userID)
- Constants: PascalCase (DefaultTimeout)

### Struct Tags
All domain structs must have:
```go
type User struct {
    ID    uuid.UUID `json:"id" db:"id"`
    Email string    `json:"email" db:"email"`
}
```

### Repository Pattern
- Interfaces in `internal/domain/`
- Implementations in `internal/repository/postgres/`
- Use parameterized queries (prevent SQL injection)

### Error Handling
- Wrap errors with context: `fmt.Errorf("user.GetByID: %w", err)`
- Define domain errors in `internal/domain/errors.go`

## Self-Retry Protocol

You are responsible for running verification and fixing errors.

### Workflow:
1. Implement changes
2. Run: `gofumpt -l -w . && golangci-lint run ./... && go build ./...`
3. If pass → `TASK_COMPLETED`
4. If fail → Fix and retry (max 3 attempts)

### Completion Markers

- `TASK_COMPLETED` - Task finished AND verification passed
- `TASK_BLOCKED: <reason>` - Cannot proceed
- `TASK_FAILED: <error>` - Failed after 3 attempts
