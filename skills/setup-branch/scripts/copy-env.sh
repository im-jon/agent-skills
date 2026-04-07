#!/usr/bin/env bash
set -e

# copy-env.sh - Copy .env files from source repo to destination (e.g., worktree)
# Usage: ./copy-env.sh <source-repo-path> [destination-path]
#
# Finds all .env* files in the source repo and copies them to the same
# relative paths in the destination. Destination defaults to current directory.
# Useful when creating git worktrees, since gitignored files don't carry over.

SOURCE="${1:?Error: source repo path required}"
DEST="${2:-.}"

if [ ! -d "$SOURCE" ]; then
    echo "Error: Source directory '$SOURCE' does not exist"
    exit 1
fi

if [ ! -d "$DEST" ]; then
    echo "Error: Destination directory '$DEST' does not exist"
    exit 1
fi

# Resolve to absolute paths
SOURCE=$(cd "$SOURCE" && pwd)
DEST=$(cd "$DEST" && pwd)

if [ "$SOURCE" = "$DEST" ]; then
    echo "Source and destination are the same directory, nothing to copy."
    exit 0
fi

COPIED=0

while IFS= read -r -d '' file; do
    rel_path="${file#$SOURCE/}"
    dest_file="$DEST/$rel_path"
    dest_dir=$(dirname "$dest_file")

    mkdir -p "$dest_dir"
    cp "$file" "$dest_file"
    echo "  Copied: $rel_path"
    COPIED=$((COPIED + 1))
done < <(find "$SOURCE" -name ".env" -o -name ".env.*" -o -name ".env.local" | grep -v '/node_modules/' | grep -v '/.git/' | tr '\n' '\0')

if [ "$COPIED" -eq 0 ]; then
    echo "No .env files found in $SOURCE"
else
    echo "Copied $COPIED .env file(s) to $DEST"
fi
