---
name: workflow-janitor
description: "Audit your skill ecosystem for contradictions, workflow gaps, stale references, redundancy, and convention drift. Use this skill whenever you want to check skill health, after upgrading Claude Code, after adding or modifying a skill, or when something in the workflow feels off."
---

# Workflow Janitor

Audit the skill ecosystem for consistency, redundancy, and drift. Check all workflow skills against each other and the root CLAUDE.md, compare custom skills to Claude Code's native features, and surface actionable findings for interactive triage.

**Announce at start:** "I'm using the workflow-janitor skill to audit your skill ecosystem."

## How It Works

Three audit passes produce findings. You present them as a report, then walk through each new finding interactively. Decisions are tracked in `tracker.json` so dismissed items don't resurface.

```
Read workflow.md + all SKILL.md files + CLAUDE.md
        |
Pass 1: Consistency (critical + important)
Pass 2: Redundancy (minor)
Pass 3: Improvement suggestions
        |
Markdown report (grouped by severity)
        |
Interactive triage (accept / dismiss / defer)
        |
Update tracker.json
```

## Files

All paths are relative to this skill's directory:

| File | Purpose |
|------|---------|
| `workflow.md` | Pipeline definition -- the source of truth for what the workflow *should* be |
| `tracker.json` | Decision history -- persists across runs |
| `knowledge/claude-code-changelog.md` | Cached Claude Code changelog (auto-updated on web fetch) |

## Step 0: Load State

1. Read `workflow.md` (this skill's dir) to get the pipeline definition
2. Read `tracker.json` to load previous decisions
3. Identify all skills listed in the pipeline table and the "Supporting skills" section

## Step 1: Read Everything

Read these files into context:

- The SKILL.md for every skill listed in `workflow.md` (pipeline + supporting)
- The root CLAUDE.md (project rules)
- Any skill-specific files referenced by SKILL.md entries (scripts, references) -- skim for rules and conventions, don't deep-read

Use subagents to read in parallel where possible. The goal is to have the full picture before starting analysis.

## Step 2: Run the Three Passes

### Pass 1: Consistency Audit (Critical + Important)

This is the most important pass. Check for:

**Contradictions (critical)** -- two sources give conflicting rules about the same topic.

How to find them: compare rules about git behavior, commit practices, formatting, file paths, tool usage, and invocation patterns across all loaded files. A contradiction is when source A says "do X" and source B says "don't do X" or "do Y instead" for the same situation.

Examples:
- Skill says "commit after completing tasks" vs CLAUDE.md says "NEVER commit unless explicitly requested"
- Skill A says "use `git add -A`" vs skill B says "stage only specific files"
- Skill says "use /old-skill-name" vs the actual skill is named "/new-skill-name"

**Workflow gaps (critical)** -- the pipeline is broken.

For each row in `workflow.md`'s pipeline table, check:
- Does the skill's SKILL.md actually mention or invoke the "hands off to" skill?
- Does the output artifact name match what the next skill expects as input?
- Are review gates enforced -- does the skill pause for user approval where `workflow.md` says it should?
- Does the skill reference the correct skill names (not old/renamed versions)?

**Stale references (important)** -- dead links.

For each SKILL.md, check:
- Skill names referenced: do they exist as directories under the skills folder?
- File paths referenced: do they exist on disk? (use Glob to verify)
- Tool/command names: are they plausible Claude Code tools? (flag obviously wrong ones)

### Pass 2: Redundancy Audit (Minor)

**Skill overlap** -- two skills covering the same ground.

Compare skill descriptions and instructions for semantic overlap. Flag when:
- Two skills give guidance on the same topic (e.g. both define how to write commit messages)
- A skill duplicates guidance already in CLAUDE.md (the root should be the single source of truth)
- A skill reimplements logic that another skill already handles

**Native feature overlap** -- custom skill does what Claude Code now does natively.

1. Try to web-fetch the changelog from `https://code.claude.com/docs/en/changelog`
2. On success: save to `knowledge/claude-code-changelog.md` with a `Last fetched: YYYY-MM-DD` header
3. On failure: fall back to the cached file if it exists
4. If no cache exists: skip this check, note the skip in the report

When a changelog is available, scan it for features that overlap with custom skills.

**Convention drift** -- inconsistent patterns across skills.

Check for:
- Path format inconsistency (forward slash vs backslash, relative vs absolute)
- Terminology differences (same concept called different names in different skills)
- Commit message format / co-author line variations
- Skill invocation syntax (e.g. `/skill-name` vs `skill-name` vs `the skill-name skill`)
- Output location conventions (where artifacts are saved)

### Pass 3: Improvement Suggestions

Based on findings from passes 1 and 2, propose concrete improvements. Each suggestion must be actionable:
- Which file(s) to change
- What the change looks like (before -> after, or a description)
- Why it matters

Don't suggest improvements that are purely cosmetic. Focus on things that would actually cause confusion or bugs in the workflow.

## Step 3: Build the Report

Present findings as a markdown report grouped by severity:

```markdown
## Workflow Janitor Report -- YYYY-MM-DD

### Critical (contradictions, workflow gaps)
1. **[WJ-NNN] Category: summary**
   Source A (file:line) says "X"
   Source B (file:line) says "Y"
   **Suggestion:** what to change

### Important (stale references)
2. **[WJ-NNN] Category: summary**
   ...

### Minor (redundancy, drift)
3. **[WJ-NNN] Category: summary**
   ...

### Previously resolved (skipped)
- [WJ-005] Dismissed on YYYY-MM-DD: "summary" -- rationale
- [WJ-008] Accepted on YYYY-MM-DD: "summary" -- what was done
```

**ID assignment:** Read tracker.json to find the highest existing ID, then increment from there. IDs are permanent -- never reuse a dismissed or accepted ID.

**Deduplication:** Skip any finding where `category` and `affected_files` match an existing tracker entry with status `accepted` or `dismissed`. Show these under "Previously resolved." Entries with status `deferred` DO resurface -- show them in the main findings with a note "(deferred from YYYY-MM-DD)".

## Step 4: Interactive Triage

After presenting the report, walk through each new finding one at a time. Use `AskUserQuestion` for each:

```
AskUserQuestion(questions=[{
  "question": "[WJ-NNN] summary\n\nSource: file -> 'conflicting text'\nSuggestion: proposed fix",
  "header": "WJ-NNN",
  "options": [
    {"label": "Accept", "description": "Fix it now -- edit the skill together"},
    {"label": "Dismiss", "description": "Not a real issue -- record rationale"},
    {"label": "Defer", "description": "Real issue but not now -- will resurface next run"}
  ],
  "multiSelect": false
}])
```

**On accept:** Present the specific edit(s) needed. Wait for user approval on each edit. Apply the changes. Record to tracker with `status: "accepted"`.

**On dismiss:** Ask for a brief rationale. Record to tracker with `status: "dismissed"` and the rationale.

**On defer:** Record to tracker with `status: "deferred"`. This item will resurface on the next run.

## Step 5: Update Tracker

After all triage decisions, write the updated `tracker.json`. Each entry follows this schema:

```json
{
  "id": "WJ-001",
  "date": "2026-04-01",
  "pass": "consistency",
  "severity": "critical",
  "category": "contradiction",
  "summary": "brainstorm auto-commits, violating CLAUDE.md",
  "affected_files": [".claude/skills/brainstorm/SKILL.md", "CLAUDE.md"],
  "status": "accepted",
  "rationale": "Removed auto-commit line from brainstorm",
  "resolved_date": "2026-04-01"
}
```

**Fields:**
- `id`: `WJ-NNN`, auto-incrementing, never reused
- `date`: when the finding was first raised
- `pass`: `consistency` | `redundancy` | `improvement`
- `severity`: `critical` | `important` | `minor`
- `category`: `contradiction` | `workflow_gap` | `stale_reference` | `skill_overlap` | `native_overlap` | `convention_drift` | `improvement`
- `status`: `accepted` | `dismissed` | `deferred` | `pending`
- `rationale`: why the decision was made (required for all statuses except pending)
- `resolved_date`: when accepted or dismissed (null for pending/deferred)

## Step 6: Summary

After triage, print a one-line summary:

```
Done. N findings: X accepted (fixed), Y dismissed, Z deferred. Tracker updated.
```

## What NOT to Audit

- Expert/domain skills (unless referenced by a workflow skill)
- Code files, test files, or git history
- Skill scripts (only check SKILL.md content and structure)
- Things that `/update-forked-skills` already handles (upstream drift)
