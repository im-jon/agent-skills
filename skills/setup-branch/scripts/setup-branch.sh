#!/usr/bin/env bash
set -e

# setup-branch.sh - Automated standard branch setup
# Usage: ./setup-branch.sh BRANCH-KEY [--slug some-slug] [repository-path]
#
# For worktree mode, use the EnterWorktree tool instead of this script.

# Parse arguments
BRANCH_KEY=""
BRANCH_SLUG=""
REPO_PATH="."
SKIP_NEXT=false

for arg in "$@"; do
    if [ "$SKIP_NEXT" = true ]; then
        BRANCH_SLUG="$arg"
        SKIP_NEXT=false
    elif [ "$arg" = "--slug" ]; then
        SKIP_NEXT=true
    elif [[ "$arg" == --slug=* ]]; then
        BRANCH_SLUG="${arg#--slug=}"
    elif [ -z "$BRANCH_KEY" ]; then
        BRANCH_KEY="$arg"
    elif [ "$REPO_PATH" = "." ]; then
        REPO_PATH="$arg"
    fi
done

if [ -z "$BRANCH_KEY" ]; then
    echo "Error: Branch key required"
    echo "Usage: ./setup-branch.sh BRANCH-KEY [--slug some-slug] [repository-path]"
    echo ""
    echo "Options:"
    echo "  --slug SLUG   Append a descriptive slug to the branch name"
    echo ""
    echo "For worktree mode, use the EnterWorktree tool instead."
    exit 1
fi

# Form the full branch name
if [ -n "$BRANCH_SLUG" ]; then
    BRANCH_NAME="${BRANCH_KEY}-${BRANCH_SLUG}"
else
    BRANCH_NAME="$BRANCH_KEY"
fi

echo "Setting up branch $BRANCH_NAME in $REPO_PATH"

cd "$REPO_PATH"

# Check if we're in a git repo
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "Error: Not a git repository"
    exit 1
fi

# Check for uncommitted or untracked changes
if ! git diff --quiet || ! git diff --cached --quiet || [ -n "$(git ls-files --others --exclude-standard)" ]; then
    echo "Found uncommitted or untracked changes. Stashing..."
    git stash push -u -m "Auto-stash before $BRANCH_NAME"
    echo "Stashed changes (restore with 'git stash pop')"
fi

# Fetch latest
echo "Fetching from origin..."
git fetch origin

# Update main
echo "Updating main branch..."
git checkout main
git pull origin main

# Check if branch exists
BRANCH_EXISTS=$(git branch -a | grep -i "$BRANCH_NAME" || true)

if [ -z "$BRANCH_EXISTS" ]; then
    # Create new branch
    echo "Creating new branch $BRANCH_NAME..."
    git checkout -b "$BRANCH_NAME"
    echo "Created branch $BRANCH_NAME from latest main"
else
    # Checkout existing branch and merge main
    echo "Branch $BRANCH_NAME exists. Checking out and merging main..."
    git checkout "$BRANCH_NAME"

    if git merge main --no-edit; then
        echo "Branch $BRANCH_NAME updated with latest main"
    else
        echo "Merge conflicts detected. Resolve conflicts and commit."
        exit 1
    fi
fi

echo ""
echo "Branch setup complete. Current branch: $(git branch --show-current)"
