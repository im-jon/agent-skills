# Generic Claude Code Workflow

A structured development workflow for Claude Code that enforces design-before-code, disciplined execution, and safe PR management. No hardcoded organization values -- works for any team using GitHub.

## The Pipeline

```
brainstorm -> write-plan -> execute-plan -> create-pr -> babysit-pr -> finish-branch
                                  ^                           |
                                  |                           v
                            setup-branch                 (PR merged)
```

| Skill | Purpose |
|-------|---------|
| **brainstorm** | Explore ideas, ask questions, produce a design doc. Hard gate: no code until design is approved. |
| **write-plan** | Turn an approved design into bite-sized implementation tasks with exact file paths and complete code. |
| **execute-plan** | Execute tasks sequentially with verification. Stop and ask when blocked. |
| **create-pr** | Create GitHub PR with safety checks (duplicate detection, mandatory user confirmation). |
| **babysit-pr** | Continuous monitoring loop: fix review comments, watch CI, alert on approval. |
| **setup-branch** | Create or switch to a feature branch, keeping it current with main. |
| **finish-branch** | Clean up after merge: delete branch/worktree, update main. |

### Expert Skills

| Skill | Purpose |
|-------|---------|
| **spec-expert** | Write and review feature specifications with EARS syntax, SHALL statements, GIVEN/WHEN/THEN criteria. Invoked by brainstorm for the Specs section. |
| **ddd-expert** | Domain-Driven Design guidance -- strategic design, tactical patterns, Event Storming, C# implementation. Includes 4 deep reference files. |
| **mcp-server-designer** | Design MCP servers with tools LLMs understand well -- descriptions as contracts, inputSchema guidance, output design, annotation hints, instruction hierarchy. |

### Maintenance

| Skill | Purpose |
|-------|---------|
| **followups** | Track deferred tasks (waiting for a release, revisiting a decision). Checks conditions, reports what's actionable. |
| **update-forked-skills** | Sync skills forked from upstream GitHub repos. Shows only new changes, respects prior divergence decisions. |
| **workflow-janitor** | Audit skills for contradictions, stale references, redundancy, and convention drift. Interactive triage with persistent tracking. |

## Installation

Copy the `skills/` directory into your project's `.claude/skills/`:

```bash
cp -r skills/ /path/to/your/project/.claude/skills/
```

### Wire into your CLAUDE.md

See [`example-claude.md`](example-claude.md) for recommended CLAUDE.md additions that activate the workflow in your project.

### Optional: Follow-ups file

The followups skill reads from `.claude/followups.json`. Create it when you add your first follow-up, or let the skill create it for you.

### Optional: Plans directory

The workflow saves design docs and implementation plans to `.claude/plans/`. Plans live under `.claude/` because they are Claude's working artifacts, not project documentation. Design docs capture the *what* for user approval; implementation plans capture the *how* for task-by-task execution. They are separated because they have different audiences and lifecycles.

```bash
mkdir -p .claude/plans/design .claude/plans/implementation
```

### Optional: Script permissions

Make the helper scripts executable:

```bash
chmod +x .claude/skills/babysit-pr/scripts/*.sh
chmod +x .claude/skills/setup-branch/scripts/*.sh
chmod +x .claude/skills/finish-branch/scripts/*.sh
```

## Customization

### Issue tracker

`setup-branch` and `finish-branch` can sync ticket status (assign, transition to "In Progress", transition to "Done") if your project has an issue tracker skill. The workflow itself is tracker-agnostic -- it delegates to whatever skill your CLAUDE.md specifies.

**No tracker skill?** The workflow works fine without one. Branch management and the full design-to-PR pipeline are unaffected.

**Have a tracker skill?** Add the configuration block to your CLAUDE.md. See [`example-claude.md`](example-claude.md) for ready-to-paste snippets for Jira, Linear, and GitHub Issues.

### Issue key in branch names

The workflow extracts issue keys from branch names (e.g., `PROJ-1234` from `PROJ-1234-add-feature`). This works with any `PREFIX-NUMBER` pattern. No configuration needed -- just name your branches accordingly.

### PR templates

`create-pr` uses a generic template (Why / What changed / Checklist). To customize, edit `skills/create-pr/SKILL.md` and replace the template section.

### Babysit-pr scripts

The `pr-threads.sh` and `pr-close.sh` scripts use the GitHub GraphQL API via `gh`. They work with any GitHub repository. Update the `allowed-tools` pattern in `babysit-pr/SKILL.md` if you move the scripts.

### Forked skills

If any of your skills are forked from an upstream repo (e.g., [obra/superpowers](https://github.com/obra/superpowers)), register them in `skills/update-forked-skills/sync-manifest.json` to track upstream changes while preserving your local customizations.

## Dependencies on Claude Code Built-ins

Some skills reference `/simplify` and `/loop`. These are **Claude Code built-in skills**, not custom skills in this repo:

- `/simplify` -- built-in code quality review. Referenced optionally by execute-plan after implementation.
- `/loop` -- built-in recurring task runner. Used by babysit-pr for continuous polling.

Both are available in Claude Code out of the box. No action needed.

## Requirements

- [Claude Code](https://claude.ai/code)
- [GitHub CLI](https://cli.github.com/) (`gh`) -- authenticated
- Git

**GitHub-specific skills:** create-pr, babysit-pr, and the PR helper scripts depend on GitHub's API via `gh`. The design pipeline (brainstorm, write-plan, execute-plan) and branch management (setup-branch, finish-branch) work with any git host.

## Design Principles

**Opinionated, not neutral.** Skills make strong recommendations. "Here's the right way" not "here are three options."

**Gate-heavy.** Critical skills force confirmations. Brainstorm requires design approval before code. Create-pr requires user confirmation. Execute-plan requires task tracking.

**Composable.** Each skill hands off to the next in sequence, but any skill can be used independently.

**Safe by default.** Check for existing PRs before creating. Confirm before publishing. Never start implementation on main. Stage specific files, not everything.
