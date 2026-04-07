# Development Workflow

The canonical pipeline for feature development. The janitor checks whether each skill actually implements the handoffs, references, and artifacts described here.

## Pipeline

| Step | Skill | Input | Output | Hands off to |
|------|-------|-------|--------|--------------|
| 1 | /brainstorm | idea or ticket | design doc | user review, then /write-plan |
| 2 | /write-plan | design doc | implementation plan | user review, then /execute-plan |
| 3 | /setup-branch | ticket or feature name | git branch | /execute-plan |
| 4 | /execute-plan | implementation plan | code changes | /simplify (optional) |
| 5 | /simplify | code changes | reviewed code | /create-pr |
| 6 | /create-pr | branch | PR | /babysit-pr |
| 7 | /babysit-pr | PR | resolved PR | /finish-branch |
| 8 | /finish-branch | merged PR | cleaned up branch | (end) |

## Review gates

These are mandatory pause points where the user must approve before the pipeline continues:

- design doc (user approves before /write-plan)
- implementation plan (user approves before /execute-plan)
- PR description (user confirms before /create-pr publishes)

## Supporting skills (invoked by workflow skills, not directly by the user)

| Skill | Invoked by | Purpose |
|-------|-----------|---------|
| /spec-expert | /brainstorm | Structure and validate requirements |
| /ddd-expert | /brainstorm (when modeling domains) | DDD strategic/tactical design guidance |
| /mcp-server-designer | /brainstorm (when designing MCP servers) | MCP tool descriptions, schemas, output design |
| /loop | /babysit-pr | Polling for PR activity |

## Maintenance skills (not part of the pipeline)

| Skill | Purpose |
|-------|---------|
| /followups | Check deferred tasks that need periodic attention |
| /update-forked-skills | Sync forked skills with upstream repos |
| /workflow-janitor | Audit skill ecosystem health (this skill) |
