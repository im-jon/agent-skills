#!/usr/bin/env bash
# Fetch unresolved review threads for a GitHub PR.
# Usage: pr-threads.sh OWNER/REPO PR_NUMBER
#
# Output: one JSON object per unresolved thread, e.g.
#   {"threadId":"PRRT_...","commentId":123,"author":"login","path":"src/foo.py","line":42,"body":"..."}
set -euo pipefail

REPO="${1:?Usage: pr-threads.sh OWNER/REPO PR_NUMBER}"
PR_NUMBER="${2:?Usage: pr-threads.sh OWNER/REPO PR_NUMBER}"
OWNER="${REPO%%/*}"
REPO_NAME="${REPO##*/}"

gh api graphql \
  -F owner="$OWNER" \
  -F name="$REPO_NAME" \
  -F number="$PR_NUMBER" \
  -f query='
query($owner: String!, $name: String!, $number: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      reviewThreads(first: 50) {
        nodes {
          id
          isResolved
          comments(first: 1) {
            nodes {
              databaseId
              author { login }
              path
              line
              body
            }
          }
        }
      }
    }
  }
}' --jq '
  .data.repository.pullRequest.reviewThreads.nodes[]
  | select(.isResolved == false)
  | {
      threadId: .id,
      commentId: .comments.nodes[0].databaseId,
      author:    .comments.nodes[0].author.login,
      path:      .comments.nodes[0].path,
      line:      .comments.nodes[0].line,
      body:      .comments.nodes[0].body
    }'
