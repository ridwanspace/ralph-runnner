# Phase 1: Core Domain

Implementation plan for the core domain layer of the Go project.

---

## Overview

This phase establishes the foundational domain models, repository interfaces, and initial implementations.

## Categories

### 1. User Module

#### Task 1.1: Create User Domain Model

**Objective**: Define the core User entity with all required fields.

**Requirements**:
- [ ] Create `internal/domain/user.go`
- [ ] Define `User` struct with:
  - ID (uuid.UUID)
  - Email (string, unique)
  - Name (string)
  - CreatedAt (time.Time)
  - UpdatedAt (time.Time)
- [ ] Add JSON and DB struct tags
- [ ] Create `NewUser()` constructor function

**Verification**:
```bash
go build ./internal/domain/...
golangci-lint run ./internal/domain/...
```

---

#### Task 1.2: Create User Repository Interface

**Objective**: Define the repository contract for User persistence.

**Requirements**:
- [ ] Create `internal/domain/user_repository.go`
- [ ] Define `UserRepository` interface with:
  - `Create(ctx context.Context, user *User) error`
  - `GetByID(ctx context.Context, id uuid.UUID) (*User, error)`
  - `GetByEmail(ctx context.Context, email string) (*User, error)`
  - `Update(ctx context.Context, user *User) error`
  - `Delete(ctx context.Context, id uuid.UUID) error`
- [ ] Define domain-specific errors (ErrUserNotFound, ErrDuplicateEmail)

**Verification**:
```bash
go build ./internal/domain/...
```

---

#### Task 1.3: Implement PostgreSQL User Repository

**Objective**: Implement the UserRepository interface for PostgreSQL.

**Requirements**:
- [ ] Create `internal/repository/postgres/user_repo.go`
- [ ] Implement all UserRepository methods
- [ ] Use parameterized queries (prevent SQL injection)
- [ ] Handle constraint violations (unique email)
- [ ] Map database errors to domain errors

**Verification**:
```bash
go build ./internal/repository/postgres/...
go test ./internal/repository/postgres/... -v
```

---

### 2. Organization Module

#### Task 2.1: Create Organization Domain Model

**Objective**: Define the Organization entity for multi-tenancy support.

**Requirements**:
- [ ] Create `internal/domain/organization.go`
- [ ] Define `Organization` struct with:
  - ID (uuid.UUID)
  - Name (string)
  - Slug (string, unique)
  - CreatedAt (time.Time)
- [ ] Add validation methods

**Verification**:
```bash
go build ./internal/domain/...
```

---

## Dependencies

```mermaid
graph TD
    T1[1.1 User Model] --> T2[1.2 User Repository Interface]
    T2 --> T3[1.3 PostgreSQL Implementation]
    T1 --> T4[2.1 Organization Model]
```

---

## Completion Criteria

- [ ] All domain models defined with proper struct tags
- [ ] Repository interfaces defined with clear contracts
- [ ] PostgreSQL implementations complete and tested
- [ ] All verification commands pass
- [ ] Code follows project conventions

---

**Phase Status**: Pending  
**Estimated Tasks**: 4  
**Estimated Duration**: 1-2 hours with Ralph Runner
