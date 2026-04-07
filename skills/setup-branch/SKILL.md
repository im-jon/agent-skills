---
name: setup-branch
description: Use when starting work on a ticket or feature and need to create or switch to a properly set up git branch
---

# Setup Branch

## Overview

Prepare a git branch for a feature or ticket, ensuring the branch exists and is up-to-date with the base branch.

## When to Use

- User says "work on TICKET-123" or "setup branch for feature X"
- Starting work on a new feature or bug fix
- Need to ensure branch is current with main

**When NOT to use:**
- Just checking out an existing branch without updates
- User explicitly says "just checkout" or "don't merge"

## Core Pattern

Always follow this sequence:

1. **Identify repository** -- infer from context or ask user
2. **Get branch name** -- from ticket key, feature description, or user input
3. **Ask about worktree** -- use AskUserQuestion to ask if user wants a git worktree
4. **Check branch existence** -- look for local and remote branches
5. **Ensure up-to-date main** -- update main branch first
6. **Create or update** -- branch from main OR merge main into existing branch

## Branch Naming

Generate a descriptive branch name:

**With ticket key:** `PROJ-1234-kebab-case-description`
**Without ticket key:** `kebab-case-description`

**Slug generation from a title/description:**
1. Lowercase everything
2. Replace non-alphanumeric characters with hyphens
3. Collapse consecutive hyphens
4. Strip leading/trailing hyphens
5. Truncate to ~40 characters at a word boundary

**Examples:**
- `"Add Slack search to assistant"` -> `PROJ-123-add-slack-search-to-assistant`
- `"[BUG] Fix NullRef in service"` -> `PROJ-456-fix-nullref-in-service`

## Quick Setup Script

For the common case (clean working directory, no conflicts), use the automation script:

```bash
# With ticket key and slug
bash <path-to>/setup-branch/scripts/setup-branch.sh TICKET-123 --slug add-search-feature

# Without slug
bash <path-to>/setup-branch/scripts/setup-branch.sh TICKET-123

# Specify repository path
bash <path-to>/setup-branch/scripts/setup-branch.sh TICKET-123 --slug add-search-feature /path/to/repo
```

The script automatically:
- Stashes uncommitted/untracked changes (if any)
- Fetches from origin
- Updates main branch
- Creates new branch OR merges main into existing branch

## Git Worktree Option

Git worktrees let you work on multiple branches simultaneously in separate directories. Always ask the user if they want one.

**Use the native `EnterWorktree` tool** if available -- it integrates with the session. Otherwise, use `git worktree add` directly.

**Worktree setup:**
1. Update main in the current repo first
2. Create worktree with `EnterWorktree(name="the-slug")` or `git worktree add`
3. Create the branch inside the worktree: `git checkout -b BRANCH-NAME`
4. Copy any gitignored config files (`.env`, etc.) from the source repo -- they won't exist in a new worktree

## Manual Implementation

### Step 1: Identify Repository

```bash
git rev-parse --show-toplevel 2>/dev/null
git remote -v
```

If not in a repository or ambiguous, ask the user.

### Step 2: Get Branch Name

**If ticket key provided** (e.g., "setup branch for PROJ-1234"):
- Extract it and generate a slug from context or ask user for a description
- Format: `PROJ-1234-the-slug`

**If no ticket key** (e.g., "setup branch for authentication bug"):
- Ask the user for a branch name or generate one from the description

### Step 3: Ask About Git Worktree

```
AskUserQuestion(questions=[{
  "question": "How would you like to set up the branch?",
  "header": "Branch type",
  "options": [
    {"label": "Standard branch", "description": "Checkout/switch in the current repo"},
    {"label": "Git worktree", "description": "Create an isolated worktree (separate directory)"}
  ],
  "multiSelect": false
}])
```

### Step 4: Handle Uncommitted Changes

```bash
git status
```

If uncommitted changes exist, ask:
- Stash (can restore later with `git stash pop`)
- Discard permanently
- Cancel setup

### Step 5: Check Branch Existence

```bash
git fetch origin
git branch -a | grep -i "BRANCH-NAME"
```

### Step 6: Ensure Up-to-Date Main

```bash
git checkout main
git pull origin main
```

### Step 7: Create or Update Branch

**If branch does NOT exist:**
```bash
git checkout -b BRANCH-NAME
```

**If branch exists:**
```bash
git checkout BRANCH-NAME
git merge main  # NOT rebase
```

**CRITICAL: Use merge, NOT rebase**
- Rebase rewrites history and complicates collaboration
- Use merge unless user explicitly requests rebase

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Skipping main update | Always update main first |
| Not checking if branch exists | Always check before creating |
| Creating branch before updating main | Wrong base -- main must be current |
| Using rebase instead of merge | Use merge (skill specifies this) |
| Not handling uncommitted changes | Check git status and ask user first |
| Not asking about worktree preference | Always ask |

## Red Flags -- STOP and Ask User

- Multiple repositories could apply
- Current directory isn't a git repository
- Uncommitted changes in current branch
- Branch exists but significantly diverged from main

## Issue Tracker Integration

After creating the branch, use the project's issue tracker to keep ticket status in sync:

1. **Read the issue** -- fetch title, description, and acceptance criteria to inform the branch slug and provide context
2. **Assign the issue** -- mark it as yours so the team knows it's in progress
3. **Transition status** -- move the issue to "In Progress" or equivalent

This is automatic -- no user confirmation needed. The branch setup implies the user is starting work.

**How to configure:** The project's CLAUDE.md should specify which issue tracker skill to use and how to invoke it. See `example-claude.md` in this repo for Jira, Linear, and GitHub Issues examples. If no tracker is configured, skip these steps silently.

## Time Pressure Is Not An Exception

The process takes 15-30 seconds. Quick means efficient, not careless.

**No exceptions:**
- Don't skip merging main
- Don't assume "setup" means "just checkout"
- Don't use rebase instead of merge
