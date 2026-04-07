# Spec Templates

Reference for the most common spec formats. Use these as starting points and adapt to the feature.

---

## Table of Contents

1. [Three-Document Model (Full SDD)](#1-three-document-model-full-sdd)
2. [Single-File Feature Spec](#2-single-file-feature-spec)
3. [API Spec](#3-api-spec)
4. [Change-Driven Spec (Bugfix / Change Request)](#4-change-driven-spec-bugfix--change-request)
5. [Architectural Decision Spec](#5-architectural-decision-spec)
6. [Quick Spec (Minimal Format)](#6-quick-spec-minimal-format)

---

## 1. Three-Document Model (Full SDD)

Used for medium-to-large features. Three files in a feature directory:

```
specs/<feature-name>/
├── requirements.md    ← what & why
├── design.md          ← how
└── tasks.md           ← work
```

### requirements.md

```markdown
# Requirements: [Feature Name]

## Overview
[2–4 sentences: what this feature does and why it exists. Focus on the business problem being solved.]

## User Stories

### Story: [Name]
**As a** [role],
**I want to** [capability],
**so that** [business value].

#### Acceptance Criteria

1. **[Criterion Name]**
   - GIVEN [precondition/context]
   - WHEN [triggering action]
   - THEN the system SHALL [expected outcome]
   - AND [additional outcome]

2. **[Criterion Name]**
   - GIVEN [precondition]
   - WHEN [action]
   - THEN [outcome]

## Requirements

### Requirement: [Name]
The system SHALL [behavior].

#### Scenario: [scenario name]
- GIVEN [precondition]
- WHEN [action]
- THEN [expected result]

#### Scenario: [unhappy path name]
- GIVEN [precondition]
- WHEN [error condition]
- THEN the system SHALL [error handling behavior]

## Non-Functional Requirements
- The system SHALL [performance requirement, e.g., "respond within 200ms at p95"]
- The system SHALL NOT [security constraint, e.g., "expose user PII in API responses"]
- While [state], the system SHALL [reliability behavior]

## Out of Scope
- [Explicitly excluded item 1]
- [Explicitly excluded item 2]

## Open Questions
- [NEEDS CLARIFICATION]: [question about ambiguous requirement]
```

### design.md

```markdown
# Design: [Feature Name]

## Overview
[1–2 sentences connecting this design to the requirements.]

## Architecture

### Components
[Diagram or list of components involved and their responsibilities]

### Data Model
```
[Entity name]
  - field: type (constraints)
  - field: type (constraints)
```

### API Contracts
```
[METHOD] /path
Request: { field: type }
Response: { field: type }
Status codes: 200 (success), 400 (validation), 401 (unauthorized), 404 (not found)
```

### Sequence Diagram
```
User → API → Service → Repository → DB
```

## Key Decisions
- **[Decision]**: [rationale and alternatives considered]

## Error Handling
- [Error condition] → [response, status code, retry behavior]

## Testing Strategy
- Unit: [what to unit test]
- Integration: [what to integration test]
- E2E: [critical paths for end-to-end tests]

## Security Considerations
- [Auth requirements, data exposure risks, input validation]
```

### tasks.md

```markdown
# Tasks: [Feature Name]

> Implement tasks in order unless marked [P] (parallelizable).

### Phase 1: Foundation
- [ ] 1. [Task name] — [what "done" looks like]
- [ ] 2. [Task name]

### Phase 2: Core Logic
- [ ] 3. [Task name] [P]
- [ ] 4. [Task name] [P]

### Phase 3: Integration & Polish
- [ ] 5. [Task name]
- [ ] 6. Write tests for [component]
- [ ] 7. Run full test suite and confirm passing
```

---

## 2. Single-File Feature Spec

For smaller features or when the three-document model is overkill. Combines requirements and light design into one file.

```markdown
# [Feature Name] Specification

## Purpose
[2–4 sentences: what this does and why it exists.]

## Scope
**Included:** [what this spec covers]
**Excluded:** [what this spec does NOT cover — prevents gold-plating]

## Requirements

### Requirement: [Name]
The system SHALL [behavior].

#### Scenario: [scenario name]
- GIVEN [precondition]
- WHEN [action]
- THEN [expected result]

#### Scenario: [failure scenario]
- GIVEN [precondition]
- WHEN [failure condition]
- THEN the system SHALL [error handling]

### Requirement: [Name]
The system SHALL [behavior].

## Non-Functional Requirements
- [Performance]: The system SHALL [measurable threshold]
- [Security]: The system SHALL NOT [forbidden behavior]

## Implementation Notes
[Optional: brief guidance on approach, constraints, preferred patterns — belongs here, not in requirements]

## Open Questions
- [NEEDS CLARIFICATION]: [question]
```

---

## 3. API Spec

For defining or documenting API endpoints, especially for client-server contracts.

```markdown
# API Specification: [API Name]

## Purpose
[What this API does and who the consumers are.]

## Base URL
`[Base path, e.g., /api/v1]`

## Authentication
[Auth method and requirements]

---

## Endpoints

### [Method] /path

**Purpose:** [One sentence]

**Request:**
```json
{
  "field": "type — description",
  "field": "type — description (required/optional)"
}
```

**Response (200):**
```json
{
  "field": "type",
  "field": "type"
}
```

**Status Codes:**
| Code | Condition |
|------|-----------|
| 200 | Success |
| 400 | Validation error — [specific invalid conditions] |
| 401 | Missing or invalid auth |
| 404 | Resource not found |
| 500 | Internal error |

**Requirements:**
- The endpoint SHALL [behavior]
- The endpoint SHALL NOT [forbidden behavior]

**Scenarios:**

#### Scenario: [success case]
- GIVEN [auth state + request state]
- WHEN [request is made]
- THEN the system SHALL return [response shape]

#### Scenario: [validation error]
- GIVEN [invalid input]
- WHEN the request is submitted
- THEN the system SHALL return 400 with [error detail format]

---

## Rate Limiting
[Limits, headers, retry behavior]

## Versioning
[How the API is versioned and what breaking changes mean]
```

---

## 4. Change-Driven Spec (Bugfix / Change Request)

For bugs or incremental changes where the current behavior needs to be precisely described.

```markdown
# Change Specification: [Bug/Change Name]

## Summary
[One sentence: what is changing and why.]

## Current Behavior
[Precise description of what happens today — be specific, include error messages if applicable]

## Expected Behavior
[Precise description of what should happen after this change]

## Root Cause (if known)
[Technical explanation of why the current behavior is wrong]

## Requirements

### Requirement: [Fix Name]
The system SHALL [correct behavior].

#### Scenario: [the bug scenario — must reproduce the bug and confirm the fix]
- GIVEN [conditions that trigger the bug]
- WHEN [action]
- THEN the system SHALL [correct outcome]

#### Scenario: [regression guard]
- GIVEN [related functionality that must not break]
- WHEN [action]
- THEN [expected outcome is unchanged]

## Regression Scope
[Areas of the codebase at risk from this change — what must be retested]

## Out of Scope
[Related issues or improvements explicitly NOT addressed here]
```

---

## 5. Architectural Decision Spec

For cross-cutting concerns, infrastructure choices, or significant design decisions.

```markdown
# Architectural Decision: [Decision Name]

## Status
[Proposed / Accepted / Superseded by: ...]

## Context
[The problem being solved and the forces at play.]

## Decision
[The approach chosen, stated clearly.]

## Rationale
[Why this approach was chosen over alternatives. What tradeoffs were made.]

## Alternatives Considered
| Option | Pros | Cons | Why Rejected |
|--------|------|------|--------------|
| [Option A] | | | |
| [Option B] | | | |

## Constraints
- The system SHALL [invariant that must always hold]
- The system SHALL NOT [what is forbidden by this decision]

## Affected Components
[List of systems, services, or components impacted]

## Migration Plan
[How existing systems transition to this approach, if applicable]

## Validation
[How we'll know this decision was correct — metrics, milestones]
```

---

## 6. Quick Spec (Minimal Format)

For very small features or when you just need to capture requirements fast. Scale up to a fuller format when scope grows.

```markdown
# [Feature] Specification

## Purpose
[2–4 sentences]

## Requirements

### [Requirement Name]
The system SHALL [behavior].

#### Scenario: [name]
- GIVEN [precondition]
- WHEN [action]
- THEN [result]

## Out of Scope
- [Excluded item]
```

---

## Choosing the Right Format

| Situation | Recommended Format |
|-----------|--------------------|
| New feature, medium-large | Three-document model |
| New feature, small | Single-file spec |
| API definition or contract | API spec |
| Bug fix or change request | Change-driven spec |
| Infrastructure/tech decision | Architectural decision spec |
| Quick capture, will expand | Quick spec |
