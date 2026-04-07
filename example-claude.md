# Example CLAUDE.md Integration

Add these sections to your project's `CLAUDE.md` to activate the workflow. Copy the blocks you need.

---

## Core workflow (always include)

```markdown
## Development Workflow

Use the skill pipeline for feature work:

1. `/brainstorm` -- explore the idea, produce a design doc (mandatory before coding)
2. `/write-plan` -- turn the approved design into an implementation plan
3. `/execute-plan` -- implement task-by-task with verification
4. `/create-pr` -- create a pull request with safety checks
5. `/babysit-pr` -- monitor for review comments and CI failures
6. `/finish-branch` -- clean up after merge

For branch management:
- `/setup-branch` to start work on a ticket or feature
- `/finish-branch` to clean up after a PR is merged

## Plans Directory

- `.claude/plans/design/` -- design documents from /brainstorm
- `.claude/plans/implementation/` -- implementation plans from /write-plan

## Follow-ups

`.claude/followups.json` tracks deferred tasks. Use `/followups` to check what's due.
When asked to "remind me to check this later", append an entry:

{
  "id": "kebab-case-slug",
  "created": "YYYY-MM-DD",
  "check_after": "YYYY-MM-DD",
  "summary": "One-line description",
  "action": "What to do when the condition is met"
}
```

---

## Issue tracker integration (pick one)

The `setup-branch` and `finish-branch` skills look for an `## Issue Tracker` section in CLAUDE.md to know how to sync ticket status. Pick the block that matches your tracker and paste it into your CLAUDE.md.

### Jira (via `acli` or a `/jira` skill)

```markdown
## Issue Tracker

Tracker: Jira
Project URL: https://yourorg.atlassian.net

When `/setup-branch` creates a branch for a ticket:
1. Read the issue: `acli jira workitem view --key "TICKET-ID"`
2. Assign to me: `acli jira workitem edit --key "TICKET-ID" --assignee "your.email@company.com"`
3. Transition: `acli jira workitem transition --key "TICKET-ID" --status "In Progress"`

When `/finish-branch` cleans up after merge:
1. Transition: `acli jira workitem transition --key "TICKET-ID" --status "Done"`
```

### Linear (via `linear` CLI or MCP)

```markdown
## Issue Tracker

Tracker: Linear
Team: YOUR-TEAM

When `/setup-branch` creates a branch for a ticket:
1. Read the issue: `linear issue view TICKET-ID`
2. Assign to me: `linear issue update TICKET-ID --assignee @me`
3. Transition: `linear issue update TICKET-ID --state "In Progress"`

When `/finish-branch` cleans up after merge:
1. Transition: `linear issue update TICKET-ID --state "Done"`
```

### GitHub Issues (via `gh`)

```markdown
## Issue Tracker

Tracker: GitHub Issues

When `/setup-branch` creates a branch for a ticket:
1. Read the issue: `gh issue view ISSUE-NUMBER`
2. Assign to me: `gh issue edit ISSUE-NUMBER --add-assignee @me`
3. Add label: `gh issue edit ISSUE-NUMBER --add-label "in-progress"`

When `/finish-branch` cleans up after merge:
1. Close the issue: `gh issue close ISSUE-NUMBER`
```

### Custom / other tracker

```markdown
## Issue Tracker

Tracker: <your tracker name>

When `/setup-branch` creates a branch for a ticket:
1. Read the issue: <command to view the ticket>
2. Assign to me: <command to assign>
3. Transition: <command to move to in-progress>

When `/finish-branch` cleans up after merge:
1. Transition: <command to move to done/closed>
```

The skills will read these instructions and execute the commands. Replace `TICKET-ID` / `ISSUE-NUMBER` with the actual ID extracted from the branch name.
