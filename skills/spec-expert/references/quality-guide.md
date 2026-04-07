# Spec Quality Guide

Reference for writing high-quality requirements, acceptance criteria, and reviewing specs for completeness.

---

## Table of Contents

1. [EARS Requirement Syntax](#1-ears-requirement-syntax)
2. [Writing SHALL Statements](#2-writing-shall-statements)
3. [GIVEN/WHEN/THEN Acceptance Criteria](#3-givenwhenthenthen-acceptance-criteria)
4. [Quality Checklist](#4-quality-checklist)
5. [Common Pitfalls with Fixes](#5-common-pitfalls-with-fixes)
6. [Severity Guide for Spec Reviews](#6-severity-guide-for-spec-reviews)

---

## 1. EARS Requirement Syntax

EARS (Easy Approach to Requirements Syntax) was developed at Rolls-Royce and is used by Airbus, NASA, Boeing, and Siemens. It provides six patterns that cover virtually every requirement type.

**The Modal Keyword Vocabulary (from IEEE 830 / RFC 2119):**

| Keyword | Meaning |
|---------|---------|
| `SHALL` | Mandatory requirement — must be implemented |
| `SHALL NOT` | Explicitly forbidden — must never happen |
| `SHOULD` | Recommended but optional |
| `MAY` | Permitted but not required |
| `WILL` | Statement of fact about the environment (not a requirement) |

### The Six EARS Patterns

#### 1. Ubiquitous (always true)
```
The <system> shall <response>.
```
Example:
```
The system SHALL validate all user inputs before processing.
```

#### 2. Event-Driven (triggered by an action)
```
When <trigger>, the <system> shall <response>.
```
Example:
```
When a user submits the registration form, the system SHALL send a verification email
within 30 seconds.
```

#### 3. State-Driven (true while a condition holds)
```
While <precondition>, the <system> shall <response>.
```
Example:
```
While an upload is in progress, the system SHALL display a progress indicator
with estimated completion time.
```

#### 4. Unwanted Behavior (failure/error handling)
```
If <trigger>, then the <system> shall <response>.
```
Example:
```
If the payment gateway returns a 5xx error, then the system SHALL retry up to 3 times
with exponential backoff (1s, 2s, 4s) and return 503 to the client after all retries fail.
```

#### 5. Optional Feature (conditional capability)
```
Where <feature is present>, the <system> shall <response>.
```
Example:
```
Where SSO is enabled for an organization, the system SHALL redirect users to the
IdP login page instead of the local login form.
```

#### 6. Complex (state + event combined)
```
While <precondition>, when <trigger>, the <system> shall <response>.
```
Example:
```
While a session is active, when 30 minutes of inactivity passes, the system SHALL
invalidate the session and redirect the user to the login page.
```

### Which Pattern to Use?

| Situation | Pattern |
|-----------|---------|
| Behavior that is always required | Ubiquitous |
| Behavior triggered by a user action | Event-Driven |
| Behavior that must hold during a state | State-Driven |
| Error handling, fallbacks, failure modes | Unwanted Behavior |
| Feature that only applies to certain configurations | Optional Feature |
| Behavior during a state, triggered by an event | Complex |

---

## 2. Writing SHALL Statements

### Good vs. Bad Requirements

| Bad | Good | Why |
|-----|------|-----|
| "Handle errors appropriately" | "If the API returns 5xx, then the system SHALL retry 3 times with 1s/2s/4s backoff and return 503" | Specific, testable |
| "Make it fast" | "The system SHALL respond within 200ms at p95 under normal load" | Measurable threshold |
| "Add pagination" | "List endpoints SHALL support cursor-based pagination; default page size SHALL be 20, maximum 100" | Complete specification |
| "Keep it secure" | "Authentication tokens SHALL expire after 24 hours. The system SHALL NOT expose PII in API responses." | Concrete constraints |
| "Show an error" | "When validation fails, the system SHALL return HTTP 400 with a JSON body containing field-level error messages" | Precise output contract |

### Rules for Good SHALL Statements

1. **One behavior per requirement.** If you need "and," you likely need two requirements.
2. **Describe outcomes, not steps.** The requirement says *what* must be true, not *how* to achieve it.
3. **Include measurable thresholds.** "Fast" → "within 200ms at p95". "Secure" → "tokens expire after 24h".
4. **Cover the failure path.** For every success requirement, ask: what if this fails?
5. **Avoid implementation prescription.** "SHALL cache for 5 minutes" (good). "SHALL use Redis" (belongs in design).
6. **Use the same word for the same concept.** Don't mix "user," "customer," "member," and "account holder" for the same thing.

---

## 3. GIVEN/WHEN/THEN Acceptance Criteria

GIVEN/WHEN/THEN comes from BDD (Behavior-Driven Development) and serves as the testable form of each requirement.

### Structure

```
GIVEN [initial context — what is true before the action]
WHEN  [triggering action or event — one action per scenario]
THEN  the system SHALL [expected outcome]
AND   [additional expected outcomes from the same action]
```

### Rules for Good Scenarios

1. **One behavior per scenario.** Multiple WHEN steps mean multiple scenarios.
2. **Declarative, not imperative.** Describe *what* happens, not step-by-step *how*.
3. **Use present tense** throughout.
4. **Keep GIVEN minimal.** Only include context that actually affects the outcome.
5. **Each scenario is independent.** No scenario should depend on a previous scenario's state.
6. **Under 10 steps** per scenario (aim for 3–7).

### Good vs. Bad Scenarios

**Bad (imperative, multi-step, ambiguous):**
```
GIVEN the user is on the login page
WHEN the user types their username
AND the user types their password
AND the user clicks Submit
THEN the session is saved AND they are redirected AND the timestamp is updated
```

**Good (declarative, single responsibility):**
```
GIVEN a registered user with valid credentials
WHEN they submit the login form
THEN the system SHALL redirect them to their dashboard

GIVEN a registered user with valid credentials
WHEN they successfully authenticate
THEN the system SHALL record their last login timestamp
```

### Error Path Scenarios (Critical!)

Every scenario for a happy path needs a corresponding unhappy path scenario:

```
GIVEN a registered user
WHEN they submit the login form with an incorrect password
THEN the system SHALL return an authentication error
AND SHALL NOT reveal whether the username or password was wrong (prevent enumeration)
AND SHALL increment the failed attempt counter for that account

GIVEN a user account with 5 consecutive failed login attempts
WHEN they attempt to log in (correct or incorrect credentials)
THEN the system SHALL reject the attempt with a lockout message
AND SHALL NOT unlock until 15 minutes have passed or admin resets the account
```

### Scenario Naming

Good scenario names describe the specific behavior being tested:
- ✓ "Valid credentials — successful redirect"
- ✓ "Incorrect password — authentication failure"
- ✓ "Account locked after 5 failed attempts"
- ✗ "Happy path"
- ✗ "Error case"
- ✗ "Test 1"

---

## 4. Quality Checklist

Use this when reviewing any spec. Mark each item ✓ (pass), ✗ (fail), or N/A.

### Structure
- [ ] Has a **Purpose** section (2–4 sentences explaining what and why)
- [ ] Has an explicit **Out of Scope** or **Scope** section
- [ ] Requirements are distinct from design (no implementation prescriptions in requirements)
- [ ] Non-functional requirements are present (performance, security, reliability)

### Requirements Quality
- [ ] Every requirement uses a precise modal keyword (SHALL, SHALL NOT, SHOULD, MAY)
- [ ] No vague qualifiers: "appropriate," "fast," "secure," "reasonable," "user-friendly"
- [ ] Every requirement is independently testable (clear pass/fail)
- [ ] Performance requirements have measurable thresholds (ms, %, count)
- [ ] Consistent vocabulary — one term per concept throughout
- [ ] Error paths have explicit requirements (not left to implementer judgment)

### Acceptance Criteria
- [ ] Every significant requirement has at least one GIVEN/WHEN/THEN scenario
- [ ] Both happy paths and unhappy paths are covered
- [ ] Each scenario covers exactly one behavior
- [ ] GIVEN sections only include context that affects the outcome
- [ ] Scenarios are declarative, not step-by-step imperative

### Completeness
- [ ] All actors/roles are defined (who can do what)
- [ ] Authorization rules are specified
- [ ] Concurrency or multi-user scenarios are addressed (if applicable)
- [ ] Data validation rules are explicit
- [ ] Ambiguities are flagged with [NEEDS CLARIFICATION], not guessed

---

## 5. Common Pitfalls with Fixes

### Pitfall 1: Vague Qualifiers

**Problem:** "The system SHALL perform well" — untestable.

**Fix:** Replace with a measurable threshold.
```
The system SHALL respond within 200ms at the 95th percentile under 100 concurrent users.
```

### Pitfall 2: Happy-Path-Only Specs

**Problem:** Only success scenarios are specified. AI agents will invent error handling.

**Fix:** For every "WHEN [action] THEN [success]", add the failure scenario.
```
# Happy path
GIVEN valid input
WHEN the form is submitted
THEN the record SHALL be created

# Required failure path
GIVEN invalid input (missing required field)
WHEN the form is submitted
THEN the system SHALL return 400 with field-level error messages
AND SHALL NOT create a partial record
```

### Pitfall 3: Implementation Leakage

**Problem:** "The system SHALL use Redis to cache the API response."

**Fix:** Specify the behavior, save the implementation choice for design.md.
```
The system SHALL cache API responses for 5 minutes.
Subsequent requests within that window SHALL be served from cache without calling the upstream API.
```

### Pitfall 4: Synonym Proliferation

**Problem:** A spec uses "user," "customer," "member," "account holder," and "person" for the same entity — each slightly different in connotation.

**Fix:** Define one canonical term and use it exclusively. Add a glossary if the domain has several distinct roles.

### Pitfall 5: Missing Out of Scope

**Problem:** No explicit exclusions, so AI interprets ambiguities as opportunities to add features.

**Fix:** Add an explicit Out of Scope section listing what this spec deliberately does NOT cover.
```
## Out of Scope
- Bulk import of records via CSV (tracked in PROJ-1234)
- Mobile-native push notifications (web notifications only)
- Audit log for admin actions (future enhancement)
```

### Pitfall 6: Monolithic Spec

**Problem:** A single massive spec file that covers everything. AI agent performance degrades with length ("curse of instructions").

**Fix:** Use the three-document model. Split requirements, design, and tasks into separate files. Reference the relevant file when asking AI to implement.

### Pitfall 7: Frozen Spec

**Problem:** Treating the spec as immutable once implementation starts. Implementation always reveals gaps.

**Fix:** Establish the rule: if a spec gap is discovered during implementation, update the spec first, then continue. The spec is a living document.

### Pitfall 8: No Review Gates

**Problem:** Writing a spec and immediately asking AI to implement without human review of the spec.

**Fix:** Always insert a human review step between phases:
```
Write spec → Human reviews → Design → Human reviews → Tasks → Human reviews → Implement
```

---

## 6. Severity Guide for Spec Reviews

Use these severity levels when flagging issues in a spec review.

| Severity | Definition | Action Required |
|----------|------------|-----------------|
| **Blocker** | Requirement is ambiguous, untestable, or conflicting — implementation would be wrong or impossible | Must be resolved before implementation begins |
| **Warning** | Requirement is incomplete, missing error path, or uses vague qualifiers — risk of misaligned implementation | Should be resolved; flag for team discussion |
| **Suggestion** | Style, consistency, or clarity improvement — spec is functional but could be clearer | Optional, recommend for long-term maintainability |

### Review Output Format

When reviewing a spec, present findings in this format:

```
## Spec Review: [Feature Name]

### Blockers (must fix before implementation)
- **[Section > Requirement name]**: [Issue description]
  Suggested fix: [Corrected requirement or clarifying question]

### Warnings (should fix, risk of misalignment)
- **[Section]**: [Issue]
  Suggested fix: [...]

### Suggestions (quality improvements)
- **[Section]**: [Issue]
  Suggested fix: [...]

### Summary
[Overall assessment — is this spec ready to implement? What's missing?]
```
