#!/usr/bin/env bash
# Reply to a PR review comment, add a reaction, and resolve the thread -- in one shot.
#
# Usage: pr-close.sh OWNER/REPO PR_NUMBER COMMENT_ID THREAD_ID REACTION BODY
#   REACTION: +1 (fixed) or -1 (declined)
#
# For FIX items: call this AFTER git push so the fix is live when the thread resolves.
# For DECLINE items: call immediately after deciding to decline.
set -euo pipefail

REPO="${1:?}"
PR_NUMBER="${2:?}"
COMMENT_ID="${3:?}"
THREAD_ID="${4:?}"
REACTION="${5:?  REACTION must be +1 or -1}"
BODY="${6:?}"

if [[ "$REACTION" != "+1" && "$REACTION" != "-1" ]]; then
  echo "Error: REACTION must be '+1' or '-1', got '$REACTION'" >&2
  exit 1
fi

echo "-> Posting reply to comment $COMMENT_ID..."
jq -n --arg body "$BODY" '{"body": $body}' \
  | gh api "repos/$REPO/pulls/$PR_NUMBER/comments/$COMMENT_ID/replies" \
      --method POST --input -

echo "-> Reacting $REACTION to comment $COMMENT_ID..."
jq -n --arg content "$REACTION" '{"content": $content}' \
  | gh api "repos/$REPO/pulls/comments/$COMMENT_ID/reactions" \
      --method POST --input -

echo "-> Resolving thread $THREAD_ID..."
gh api graphql \
  -F threadId="$THREAD_ID" \
  -f query='
mutation($threadId: ID!) {
  resolveReviewThread(input: {threadId: $threadId}) {
    thread { isResolved }
  }
}' --jq '"  resolved: \(.data.resolveReviewThread.thread.isResolved)"'
