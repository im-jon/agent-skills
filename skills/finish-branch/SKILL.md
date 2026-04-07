---
name: finish-branch
description: Use when finishing work on a feature branch -- cleans up branch/worktree and updates main
---

# Finish Branch

## Overview

Clean up after completing work on a feature branch: verify PR is merged, remove the branch or worktree, and update main.

## When to Use

- User says "finish this branch" or "done with this feature"
- PR has been merged and branch is ready for cleanup
- Need to clean up local branch or worktree

**When NOT to use:**
- PR has not been merged yet
- User wants to keep the branch for reference
- User is just switching branches temporarily

## Core Pattern

Always follow this sequence:

1. **Identify current branch** -- get the current branch or worktree
2. **Verify PR merged** -- ask user to confirm PR is merged
3. **Clean up workspace** -- remove worktree OR delete branch and switch to main
4. **Update main** -- pull latest changes

## Quick Cleanup Script

For the common case (clean working directory, PR merged):

```bash
# With branch/ticket key and repo path (works from any directory)
bash <path-to>/finish-branch/scripts/finish-branch.sh BRANCH-NAME /path/to/repo

# Auto-detect from branch name (must run from inside the repo)
bash <path-to>/finish-branch/scripts/finish-branch.sh
```

The script automatically:
- Detects if the branch lives in a worktree or regular branch
- Verifies working directory is clean
- Checks out main and removes the worktree OR deletes the branch
- Runs `git worktree prune` to clean up stale registrations
- Updates main branch with latest changes

## Manual Implementation

### Step 1: Identify Current Branch/Worktree

```bash
CURRENT_BRANCH=$(git branch --show-current)

# Check if we're in a worktree
GIT_COMMON_DIR=$(git rev-parse --git-common-dir)
GIT_DIR=$(git rev-parse --git-dir)
if [ "$GIT_COMMON_DIR" != "$GIT_DIR" ]; then
    IS_WORKTREE=true
else
    IS_WORKTREE=false
fi
```

### Step 2: Verify PR is Merged

**Always ask the user to confirm:**

```
AskUserQuestion(questions=[{
  "question": "Has the pull request for this branch been merged?",
  "header": "PR Status",
  "options": [
    {"label": "Yes, PR is merged", "description": "Continue with cleanup"},
    {"label": "No, not yet", "description": "Cancel -- merge the PR first"}
  ],
  "multiSelect": false
}])
```

**If PR is not merged:** Stop and suggest using `create-pr` or `babysit-pr` if needed.

### Step 3: Clean Up Workspace

#### If in a Worktree:

```bash
WORKTREE_PATH=$(pwd)
MAIN_REPO=$(git rev-parse --git-common-dir | sed 's/\.git$//')

cd "$MAIN_REPO"
git checkout main
git worktree remove "$WORKTREE_PATH" --force
git worktree prune
```

**Worktree removal notes:**
- On Windows, `git worktree remove` with absolute paths may fail -- use the directory name relative to the repo root instead
- If `rm -rf` fails with "Device or resource busy", a terminal or IDE is open inside that directory
- If the directory persists after removal, use `git stash` before pulling main

#### If in a Regular Branch:

```bash
git checkout main
git branch -D "$CURRENT_BRANCH"
```

### Step 4: Update Main

```bash
git stash  # in case of lingering untracked files
git pull origin main
```

## Safety Checks

Before starting cleanup, verify:

1. **Working directory is clean** -- no uncommitted changes
   ```bash
   git status --porcelain
   ```

2. **Not on main/master** -- can't finish the main branch
   ```bash
   if [ "$CURRENT_BRANCH" = "main" ] || [ "$CURRENT_BRANCH" = "master" ]; then
       echo "Error: Cannot finish main/master branch"
       exit 1
   fi
   ```

3. **PR is merged** -- always confirm with user first

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Not verifying PR is merged | Always ask before cleaning up |
| Deleting branch before switching | Switch to main first |
| Forgetting to pull main after switching | Always update main after cleanup |
| Not detecting worktree correctly | Check git-common-dir vs git-dir |
| Using absolute path with `git worktree remove` on Windows | Use relative directory name |
| `git pull` failing after worktree cleanup | Run `git stash` first |

## Red Flags -- STOP and Ask User

- PR is not merged yet
- Current branch is "main" or "master"
- Uncommitted changes exist
- User is not in a git repository

## Issue Tracker Integration

After cleanup, use the project's issue tracker to close the loop:

- **Transition status** -- move the issue to "Done" or equivalent

Extract the ticket ID from the branch name (e.g., `PROJ-1234` from `PROJ-1234-add-feature`). This is automatic -- no user confirmation needed, since the PR merge already confirms the work is complete.

**How to configure:** The project's CLAUDE.md should specify which issue tracker skill to use and how to invoke it. See `example-claude.md` in this repo for Jira, Linear, and GitHub Issues examples. If no tracker is configured, skip this step silently.

## Integration with Other Skills

Typical development cycle:
1. Use `setup-branch` to start work -> creates branch
2. Write code, commit changes
3. Use `create-pr` to create pull request
4. Use `babysit-pr` to watch for comments and CI
5. Use `finish-branch` to clean up -> removes branch/worktree, updates main
