---
name: followups
description: >
  Check deferred follow-up tasks from followups.json. Reads each due item,
  checks its condition, and reports whether it's actionable or needs snoozing.
  Use this skill when the user types /followups, asks to "check my followups",
  "any pending followups?", "what's due today?", or wants to review deferred
  tasks at the start of a session.
user-invocable: true
argument-hint: ["all" to include future items]
allowed-tools: Bash, Read, Write, Glob, Grep, Agent, WebFetch, AskUserQuestion
---

# Follow-ups

Process deferred follow-up tasks from `.claude/followups.json` (relative to the project root). Each item represents something that needs periodic checking -- waiting for an upstream release, revisiting a decision, verifying a deployment.

The job is to check conditions and report. Never execute the action steps automatically.

## How it works

### Step 1: Load items

Read `.claude/followups.json`. If the file is missing or empty, say "No follow-ups configured." and stop.

If the argument is `all`, show every item regardless of date. Otherwise, filter for items where `check_after <= today`.

If no items are due, report the next upcoming one:
> No follow-ups due today. Next: "Check if dependency released the fix" on April 5.

### Step 2: Check each due item

For each due item, read its `summary`, `context`, `action`, and `references` fields to understand what needs checking. The `action` field contains natural language instructions that may include shell commands, URLs to check, or package versions to look up.

Run whatever check the action describes. Examples:
- "Run `pip index versions fastmcp`" -> run the command, check the output
- "Check if PR #123 is in the latest release" -> fetch the release notes or changelog
- "Verify the deployment went through" -> hit a health endpoint

Use your judgment to pick the right tool (Bash, WebFetch, Grep, etc.) based on what the action says.

### Step 3: Report each item

For each item, determine one of two outcomes:

**Not yet actionable** -- the condition isn't met:
- Report one line: what you checked and what you found
- Snooze: bump `check_after` to 3 days from today (not from the original date)
- Write the updated JSON back to disk immediately

Example:
> **dependency-fix** -- Still no release past 3.1.1. Snoozed to April 5.

**Actionable** -- the condition is met:
- Report what you found
- Show the action steps from the `action` field
- Use `AskUserQuestion` to ask what the user wants to do:
  - "Act on it" -- leave the item in the file (user or another skill handles it)
  - "Dismiss" -- remove the item from the JSON file and write back to disk
  - "Snooze" -- bump `check_after` by 3 days like a not-yet item

Example:
> **dependency-fix** -- v3.2.0 released, includes PR #123.
> Action: bump dependency, remove workaround patch, close issue.

### Step 4: Summary

After all items are processed, print a brief tally:

```
Follow-ups: 3 checked
  Actionable: 1 (dependency-fix)
  Snoozed: 2 (next check: April 5)
```

## Writing back to disk

When snoozing or dismissing items, update the JSON file in place. Read the current content, modify the relevant item(s), and write the entire array back. Preserve formatting (2-space indent).

## Error handling

- **Malformed JSON**: Report the parse error and stop. Don't silently skip.
- **A check command fails**: Report the error for that item, snooze it, and continue to the next item.
- **Network unreachable**: Report it, snooze the item, move on.

## File format reference

```json
[
  {
    "id": "kebab-case-slug",
    "created": "YYYY-MM-DD",
    "check_after": "YYYY-MM-DD",
    "summary": "One-line description of what to check",
    "context": "Why this follow-up exists (optional)",
    "action": "What to do when the condition is met",
    "references": { "key": "url" }
  }
]
```

Required: `id`, `created`, `check_after`, `summary`, `action`.
Optional: `context`, `references`.

## Adding follow-ups

When the user says "add this to followups" or "remind me to check this later", append an entry to `.claude/followups.json` with the fields above. Convert relative dates to absolute dates (e.g., "next Thursday" -> "2026-04-09"). Create the file if it doesn't exist.
