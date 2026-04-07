#!/usr/bin/env bash
set -e

# finish-branch.sh - Automated branch cleanup after completing work
# Usage: ./finish-branch.sh [BRANCH-KEY] [REPO-PATH]
#
# When REPO-PATH is provided, operates entirely via 'git -C' so the script
# can be invoked from any directory (no cd required).
#
# Examples:
#   ./finish-branch.sh feature-branch /path/to/repo
#   ./finish-branch.sh  # auto-detect from CWD

BRANCH_KEY="$1"
REPO_PATH="${2:-}"

# -- Mode: repo path provided (works from any directory) ---------------------
if [ -n "$REPO_PATH" ]; then
    REPO_PATH="${REPO_PATH%/}"  # strip trailing slash

    if [ -z "$BRANCH_KEY" ]; then
        echo "Error: BRANCH_KEY is required when REPO_PATH is provided"
        echo "Usage: finish-branch.sh BRANCH-KEY /path/to/repo"
        exit 1
    fi

    REPO_NAME=$(basename "$REPO_PATH")
    WORKTREE_NAME="${REPO_NAME}-${BRANCH_KEY}"
    PARENT_DIR=$(dirname "$REPO_PATH")
    WORKTREE_PATH="${PARENT_DIR}/${WORKTREE_NAME}"

    # Determine if branch lives in a worktree or a regular branch
    WORKTREE_LIST=$(git -C "$REPO_PATH" worktree list --porcelain)
    if echo "$WORKTREE_LIST" | grep -q "worktree $WORKTREE_PATH"; then
        IS_WORKTREE=true
        echo "Detected worktree at: $WORKTREE_PATH"
    else
        CURRENT_BRANCH=$(git -C "$REPO_PATH" branch --show-current)
        if echo "$CURRENT_BRANCH $BRANCH_KEY" | grep -q "$BRANCH_KEY"; then
            IS_WORKTREE=false
            echo "Detected regular branch: $BRANCH_KEY"
        else
            BRANCH_EXISTS=$(git -C "$REPO_PATH" branch --list "$BRANCH_KEY")
            if [ -z "$BRANCH_EXISTS" ]; then
                echo "Error: No worktree or branch found for $BRANCH_KEY in $REPO_PATH"
                exit 1
            fi
            IS_WORKTREE=false
        fi
    fi

    # Safety check: worktree working directory is clean
    if [ "$IS_WORKTREE" = true ] && [ -d "$WORKTREE_PATH" ]; then
        if ! git -C "$WORKTREE_PATH" diff --quiet || ! git -C "$WORKTREE_PATH" diff --cached --quiet; then
            echo "Error: Worktree has uncommitted changes"
            git -C "$WORKTREE_PATH" status --short
            exit 1
        fi
    fi

    echo "Checking out main branch..."
    git -C "$REPO_PATH" checkout main

    if [ "$IS_WORKTREE" = true ]; then
        echo "Removing worktree..."
        git -C "$REPO_PATH" worktree remove "$WORKTREE_PATH" --force
        git -C "$REPO_PATH" worktree prune
        echo "Removed worktree at $WORKTREE_PATH"
    else
        echo "Deleting branch $BRANCH_KEY..."
        git -C "$REPO_PATH" branch -D "$BRANCH_KEY"
        echo "Deleted branch $BRANCH_KEY"
    fi

    echo "Updating main branch..."
    git -C "$REPO_PATH" pull origin main

    echo ""
    echo "Branch cleanup complete!"
    echo "Current branch: $(git -C "$REPO_PATH" branch --show-current)"
    exit 0
fi

# -- Mode: CWD-based (must run from inside the repo) ------------------------

CURRENT_BRANCH=$(git branch --show-current)

# Extract branch key from branch name if not provided
if [ -z "$BRANCH_KEY" ]; then
    BRANCH_KEY="$CURRENT_BRANCH"
fi

echo "Finishing work on branch: $CURRENT_BRANCH"

# Safety check: not on main/master
if [ "$CURRENT_BRANCH" = "main" ] || [ "$CURRENT_BRANCH" = "master" ]; then
    echo "Error: Cannot finish main/master branch"
    exit 1
fi

# Safety check: working directory is clean
if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Error: Working directory has uncommitted changes"
    echo "Please commit or stash your changes first"
    git status --short
    exit 1
fi

# Check if we're in a worktree
GIT_COMMON_DIR=$(git rev-parse --git-common-dir)
GIT_DIR=$(git rev-parse --git-dir)

if [ "$GIT_COMMON_DIR" != "$GIT_DIR" ]; then
    IS_WORKTREE=true
    WORKTREE_PATH=$(pwd)
    MAIN_REPO=$(echo "$GIT_COMMON_DIR" | sed 's/\.git$//')
    echo "Detected worktree at: $WORKTREE_PATH"
else
    IS_WORKTREE=false
    echo "Detected regular branch: $CURRENT_BRANCH"
fi

if [ "$IS_WORKTREE" = true ]; then
    echo "Switching to main repository..."
    cd "$MAIN_REPO"
fi

echo "Checking out main branch..."
git checkout main

if [ "$IS_WORKTREE" = true ]; then
    echo "Removing worktree..."
    git worktree remove "$WORKTREE_PATH" --force
    git worktree prune
    echo "Removed worktree at $WORKTREE_PATH"
else
    echo "Deleting branch $CURRENT_BRANCH..."
    git branch -D "$CURRENT_BRANCH"
    echo "Deleted branch $CURRENT_BRANCH"
fi

echo "Updating main branch..."
git pull origin main

echo ""
echo "Branch cleanup complete!"
echo "Current branch: $(git branch --show-current)"
