---
name: babysit-pr
description: "Use when the user wants to watch, babysit, or fix a PR. Continuously monitors review comments and CI checks using /loop. Trigger for: \"babysit PR\", \"watch the PR\", \"fix PR comments\", \"address review feedback\", \"monitor the PR\", or any variant."
allowed-tools: Bash(gh *), Bash(bash */babysit-pr/scripts/*)
---

# Babysit PR

## Overview

Continuously watches a PR: fixes review comments, monitors CI checks, and alerts on approval or merge.

**Flow:** detect PR -> initial fix pass -> start `/loop` -> watch comments + CI -> repeat until done.

After fixing existing comments, don't stop. Start a loop that catches new comments as reviewers respond, monitors CI for failures, and reports when the PR is approved or merged.

## Scripts

Two helper scripts live in `scripts/` next to this file. Use them for all GitHub API operations.

**`scripts/pr-threads.sh OWNER/REPO PR_NUMBER`**
Fetches all unresolved threads. Output: one JSON object per thread with `threadId`, `commentId`,
`author`, `path`, `line`, `body`.

**`scripts/pr-close.sh OWNER/REPO PR_NUMBER COMMENT_ID THREAD_ID REACTION BODY`**
Posts a reply, adds a reaction, and resolves the thread -- all in one call.
- `REACTION`: `+1` for fixed, `-1` for declined
- For FIX items: call **after** `git push` so the fix is live when the thread resolves
- For DECLINE items: call immediately

---

## Source of Truth: Who to Trust

**Human reviewers** -- treat as authoritative. They know the codebase and the team's
conventions. NEVER decline a human comment without first using AskUserQuestion to confirm
with the user. Even when you have a clear rationale, the user must approve the dismissal
before you reply and resolve the thread.

**AI bots (Copilot, etc.)** -- verify against the actual code before acting. When valid, fix it like any other comment. When wrong, **destroy it.** AI bots tend to over-report -- they flag non-issues to justify their existence, suggest guards for conditions that can't happen, and nitpick style that's consistent with the rest of the codebase. Verify each one against the actual code. Fix real issues; dismiss noise.

When dismissing a wrong AI bot comment, be brutally direct. Identify precisely what it got wrong and make clear this was a bad suggestion. No diplomacy. No hedging. No "valid concern but." Name the exact thing it missed.

---

## Priority Rules

**Review comments before CI.** Always address reviewer feedback before investigating CI failures.
A new commit from fixing comments retriggers all checks anyway, so diagnosing a failing build
that's about to be superseded is wasted work. Exception: CI failed on something completely
unrelated to the review comments (e.g., infra flake) -- investigate in parallel.

**Human comments before bot comments.** Humans are waiting for a response. Bots are not.

---

## Phase 1: Detect the PR

```bash
# Get current branch and find the open PR
BRANCH=$(git branch --show-current)
gh pr list --head "$BRANCH" --state open --json number,url

# Fetch initial state
bash scripts/pr-threads.sh <OWNER/REPO> <PR_NUMBER>
gh pr checks <PR_NUMBER>
gh pr view <PR_NUMBER> --json reviewDecision,state
```

Report the initial state to the user: number of unresolved threads, CI status, review status.

If there's no open PR for the current branch, tell the user and exit.

---

## Phase 2: Initial Fix Pass

If there are unresolved threads, run the full **Fix Flow** (see below).

If no unresolved threads, skip straight to Phase 3.

If CI is already failing, report which checks failed and offer to investigate before starting the loop.

---

## Phase 3: Start Babysitting

After the initial fix pass (or if nothing to fix), invoke `/loop` to continuously watch.

### Adaptive Polling

Choose the initial interval based on current state:

| State | Interval | Rationale |
|-------|----------|-----------|
| CI pending or failing | `1m` | Active -- need fast feedback |
| Unresolved threads exist | `1m` | Reviewer may be in-flight |
| All green, waiting on review | `5m` | Nothing to act on yet |

**Backoff rule:** after 5 consecutive silent ticks (nothing changed), stop the loop and restart
with the next tier: `1m -> 5m`. Max interval is `5m`. Reset to `1m` immediately on any state
change (new commit, new comment, CI failure, review submitted).

### Loop Prompt

```
/loop <INTERVAL> Babysit PR #<NUMBER> in <OWNER/REPO>. Each tick:
1. Fetch unresolved threads: `bash <path-to>/babysit-pr/scripts/pr-threads.sh <OWNER/REPO> <NUMBER>`
2. Check CI: `gh pr checks <NUMBER>`
3. Check PR state: `gh pr view <NUMBER> --json reviewDecision,state`

Priority: handle review comments BEFORE investigating CI failures (a push retriggers checks).

**If PR merged or closed** -> report and offer /finish-branch. Then stop the loop.
**If approved + all checks green** -> offer to merge:
```
AskUserQuestion(questions=[{
  "question": "PR is approved and all checks are green. Merge it?",
  "header": "Merge",
  "options": [
    {"label": "Yes, squash merge", "description": "Squash merge and delete the branch"},
    {"label": "Yes, merge commit", "description": "Create a merge commit and delete the branch"},
    {"label": "No, don't merge", "description": "Leave the PR open"}
  ],
  "multiSelect": false
}])
```
If yes, run `gh pr merge <NUMBER> --squash --delete-branch` (or `--merge`). Then offer /finish-branch.
**If new unresolved threads** -> run the full fix flow (triage -> plan -> confirm -> execute -> push -> resolve).
**If CI checks failed (new failure) and no unresolved threads** -> report which checks failed. Offer to investigate.
**If CI recovered** -> report "CI is green again."
**If nothing changed** -> stay silent (no output).
**If 5 consecutive silent ticks** -> stop this loop and restart with a longer interval. Report the interval change.

Rules:
- All PR thread replies must be prefixed with a bot indicator (e.g., robot emoji)
- Human reviewer comments: NEVER dismiss without AskUserQuestion confirmation
- Wrong AI bot comments: dismiss with brutal honesty
- Stage only specific files, never `git add -A` or `git add .`
- Push before closing FIX threads
```

Tell the user: *"Babysitting PR #<NUMBER> at <INTERVAL> intervals. Watching for comments and CI."*

---

## Fix Flow

This is the workflow for handling unresolved threads, used in both the initial pass and loop ticks.

### Step 1: Triage

Before touching any code, read every affected file and triage each thread into one of three verdicts:

| Verdict | Criteria | Action |
|---------|----------|--------|
| **FIX** | Valid issue, clear fix, within scope of this PR | Apply the fix |
| **DISMISS** | Invalid, based on misunderstanding, or out of scope | Reply with reasoning, resolve thread |
| **ESCALATE** | Needs human judgment -- ambiguous, architectural, or risky | Flag for the user |

**Default verdicts by source:**
- **Human reviewer** -> default FIX. Only DISMISS with user confirmation via AskUserQuestion. ESCALATE if ambiguous.
- **AI bot** -> verify against the code. FIX if valid. DISMISS with brutal honesty if wrong.

Every verdict MUST include a one-line **Reason** -- why this verdict and not the other two.

### Step 2: Build the Plan

Present the triage as a structured plan:

```
## Triage Plan

**Thread 1** -- [author] on [file:line]
> "[comment summary]"
Verdict: FIX
Reason: Typo is real, straightforward rename.
- Edit `path/to/file.ts` line 42: change X to Y

**Thread 2** -- [bot] on [file:line]
> "[comment summary]"
Verdict: DISMISS
Reason: Exact comparison breaks on plural-form differences. Normalized comparison is correct.
- Proposed reply: "..."

**Thread 3** -- [author] on [file:line]
> "[comment summary]"
Verdict: ESCALATE
Reason: Touches architecture -- unsure whether this migration is in scope for this PR.
```

Show the plan to the user and ask: *"Does this look right? Any adjustments before I proceed?"*

Wait for confirmation. Adjust based on feedback, then proceed.

### Step 3: Execute the Plan

**FIX items:** Read the file, make the change, verify correctness. For changes that affect related files, fix all of them. Run relevant checks. Don't close the thread yet -- do that after pushing.

**DISMISS items:** Close each thread immediately via `pr-close.sh` with `-1` reaction.

**ESCALATE items:** Use AskUserQuestion with the specific question that's blocking you.

### Step 4: Commit and Push

Stage only the files you changed:

```bash
git add src/foo.ts src/bar.ts  # specific files only
git commit -m "fix: address PR review comments

- Fix typo in resources
- Update config annotations

Co-Authored-By: Claude <noreply@anthropic.com>"
git push
```

### Step 5: Close Fixed Threads

After pushing, close every FIX thread via `pr-close.sh` with `+1` reaction.

### Step 6: Report

```
Fixed (2):
  - Typo "occured" -> "occurred" in resources.json
  - Config annotations updated in all 4 files

Dismissed (1):
  - Bot / locale sync: replied with rationale

Escalated (1):
  - Event bus refactor: flagged for user

Commit: abc1234 -- pushed
```

---

## Common Pitfalls

**Skipping the plan step** -- it's tempting to just start fixing. Don't. The plan catches
misunderstandings before they cost time.

**Closing FIX threads before pushing** -- always push first. The thread should resolve to a
visible commit, not thin air.

**Staging unrelated work** -- use `git add <specific files>`, not `git add -A` or `git add .`.

**Pre-commit hook failure** -- read the error, fix the flagged issues, re-stage, and commit again. Do NOT use `--no-verify`.

**Investigating CI before fixing review comments** -- review-first. A push from fixing comments
retriggers CI, so the current failure may be moot.

**Triage without a reason** -- every FIX/DISMISS/ESCALATE verdict must have a one-line reason.
"It's wrong" is not a reason. "Exact-key comparison breaks on plural forms" is.

**Being noisy when nothing changed** -- the loop should stay completely silent when there's no new activity.
