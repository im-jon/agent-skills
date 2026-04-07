---
name: create-pr
description: Use when user wants to create or open a pull request for their current branch changes, needs PR created in GitHub
---

# Create Pull Request

## Overview
Creates pull requests with safety checks, proper descriptions, and optional issue tracker prefix. Uses GitHub CLI (`gh`).

## When to Use
- User asks to "create a PR" or "open a PR"
- User wants to create pull request for current changes
- After generating PR description, if user wants to actually create it

## When NOT to Use
- User just wants PR description without creating
- User wants to check PR status (use `gh pr view` or /babysit-pr)
- User wants to review existing PRs

## Core Workflow

1. **Detect repo context** -- verify we're in a git repo, determine GitHub remote
2. **Get current branch** -- extract branch name, detect issue key if present
3. **Check for existing PR** (NEVER skip) -- prevent duplicates
4. **Generate PR description** -- analyze changes, write description
5. **Confirm with user** (NEVER skip) -- show title + description, get approval
6. **Create PR** -- use `gh pr create`
7. **Report success** -- show PR URL
8. **Offer /babysit-pr** -- monitor for review comments and CI

## Step-by-Step Process

### 1. Detect Repository Context

```bash
git rev-parse --show-toplevel 2>/dev/null
git remote get-url origin
```

If not in a git repo, inform the user and exit.

### 2. Get Branch and Extract Issue Key

```bash
branch=$(git branch --show-current)
# Try to extract an issue key (e.g., PROJ-1234, #123, etc.)
issue_key=$(echo "$branch" | grep -oE '[A-Z]+-[0-9]+' | head -1)
```

**Supported patterns:**
- `PROJ-1234-feature-name` -> Extract "PROJ-1234"
- `feature/PROJ-1234-description` -> Extract "PROJ-1234"
- `fix-some-bug` -> No issue key (handle gracefully)

**If no issue key found:** Proceed without one. Don't block PR creation over a missing key.

### 3. Check for Existing PR (NEVER SKIP)

**This check is MANDATORY. No exceptions.**

```bash
gh pr list \
  --head "$branch" \
  --state open \
  --json number,url
```

**If PR exists:**
- Report PR URL to user
- EXIT (do not create duplicate)

### 4. Generate PR Description

**Get changes:**
```bash
git diff --stat main...HEAD
git diff main...HEAD
git log main..HEAD --oneline
```

**PR description template:**

```markdown
## Why

[The motivation -- what problem existed before this PR, who was affected, and why this needed solving.]

## What changed

[Conceptual explanation of the solution. Bold key components. Include a usage example when it shows how to use the new thing.]

## Checklist
- [ ] PR is small, focused, and easy to review
- [ ] Code follows KISS / YAGNI / POLA
- [ ] Changes are backward-compatible
- [ ] Tests cover the new behavior
```

**Writing guidance:**

Read the diff and commits to understand *what happened*, then write prose that explains *why it matters* and *what the solution is conceptually*.

**## Why** answers: What was missing or broken before? Who needed this? What constraint or gap did this solve? Write 2-4 sentences of context. Don't describe code -- describe the situation.

**## What changed** answers: What is the solution, framed conceptually? Introduce key new types, APIs, or patterns with bold text. If the PR adds something callers will use, show a usage example. Focus on the shape of the solution, not every file touched.

**When the Why is not clear from context, ask before generating:**

If the motivation cannot be inferred from commits, branch name, or the user's request, use AskUserQuestion:
```
"What's the motivation behind this PR? What problem does it solve?"
```

### 5. Confirm with User (NEVER SKIP)

**This confirmation is MANDATORY. No exceptions.**

Use AskUserQuestion to show the exact title and description preview. Options:
- Yes, create it
- No, let me edit first
- Cancel

**If user says No or Cancel:** EXIT

### 6. Create PR with GitHub CLI

```bash
gh pr create \
  --title "[PROJ-1234] Feature description" \
  --body "$PR_BODY" \
  --base main \
  --head "$branch"
```

**Title format:**
- With issue key: `[PROJ-1234] Brief description`
- Without issue key: `Brief description`

### 7. Report Success

Show user:
- PR title
- PR URL

### 8. Offer to Babysit the PR

```
AskUserQuestion(questions=[{
  "question": "Start babysitting this PR for review comments and CI failures?",
  "header": "Babysit",
  "options": [
    {"label": "Yes, babysit", "description": "Continuously watch for comments, CI checks, and approval"},
    {"label": "No, skip", "description": "Don't monitor -- I'll check manually"}
  ],
  "multiSelect": false
}])
```

If yes, invoke `/babysit-pr`.

## Iron Rules (NEVER VIOLATE)

### 1. ALWAYS Check for Existing PR
**No exceptions.** Not when user says "I already checked." Not when user claims urgency. Check takes 2 seconds.

### 2. ALWAYS Confirm with User
**No exceptions.** Not when user says "just do it." User needs final review before publishing. Cannot undo PR creation.

### 3. ALWAYS Prefix Title with Issue Key (When Available)
When an issue key is extracted from the branch name, prefix the title with it in square brackets: `[PROJ-1234] Description`.

## What's Flexible (Use Judgment)

**When user provides title/description directly:**
- USE their content if it's reasonable
- SUGGEST improvements if needed
- STILL prefix with issue key if available
- STILL check for existing PR and confirm

**When user has time pressure:**
- ACCEPT shorter/simpler descriptions
- SKIP detailed commit analysis
- ACCEPT user's summary of changes
- STILL must check for existing PR (3 seconds)
- STILL must confirm with user (5 seconds)

## Rationalizations -- STOP and Comply

| Excuse | Reality |
|--------|---------|
| "User says they already checked for existing PR" | Check anyway. Takes 2 seconds. |
| "User is in a hurry" | Checks take <5 seconds total. |
| "User trusts me to do this right" | Trust means following process. |
| "Description is perfect, no need to confirm" | User needs to review before publishing. |

**All of these mean: Follow the workflow. No shortcuts.**

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Skipping existing PR check | Always check programmatically |
| Creating PR without user confirmation | Always confirm with AskUserQuestion |
| Missing issue key prefix when available | Extract from branch name |
| Using wrong base branch | Default to main, ask if unclear |

## Handling Authentication

```bash
gh auth status || gh auth login
```
