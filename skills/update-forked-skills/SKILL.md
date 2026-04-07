---
name: update-forked-skills
description: Sync forked skills with their upstream GitHub repositories, showing only new upstream changes and respecting prior decisions.
---

# Update Forked Skills

Sync local skills forked from upstream GitHub repositories while preserving intentional divergences.

**Manifest:** `.claude/skills/update-forked-skills/sync-manifest.json` (relative to project root)

## Manifest Structure

The manifest tracks multiple upstream repos and maps each local skill to its source:

```json
{
  "upstreams": {
    "<key>": { "repo": "owner/repo", "branch": "main", "last_synced_sha": "...", "last_synced_date": "..." }
  },
  "skills": {
    "<local-skill-name>": {
      "upstream": "<key>",
      "local_path": ".claude/skills/<name>/SKILL.md",
      "upstream_path": "skills/<upstream-name>/SKILL.md",
      "decisions": [...]
    }
  }
}
```

Each skill points to an upstream by key. Each upstream tracks its own SHA independently.

## Process

### Step 1: Check for upstream changes

1. Read the manifest file
2. For each upstream in `upstreams`, fetch the latest commit SHA:
   ```
   gh api repos/{repo}/commits/{branch} --jq '.sha'
   ```
3. Collect which upstreams have changed (SHA differs from `last_synced_sha`)
4. If none changed -- report "All upstreams up to date" and stop

### Step 2: Fetch upstream diffs

For each skill whose upstream has changed, get the diff between the last synced SHA and current HEAD:

```
gh api repos/{repo}/compare/{last_synced_sha}...{branch} --jq '.files[] | select(.filename == "{upstream_path}") | .patch'
```

If no diff for a skill's file -- that skill had no upstream changes, skip it.

### Step 3: Filter against decisions

For each upstream change (hunk), check it against the skill's `decisions` array:

- If a change re-introduces something we deliberately removed -> **skip it**, note in summary
- If a change modifies something we deliberately changed -> **skip it**, note in summary
- If a change touches an area we haven't customized -> **present it** for review
- If a change is entirely new content (new section, new guidance) -> **present it** for review

**How to match:** Compare the semantic intent of each hunk against decision descriptions. A decision like "Removed TDD emphasis" should match hunks that add TDD-related steps, test-first language, or red-green-refactor patterns.

### Step 4: Present changes for review

For each skill with reviewable changes, present them grouped:

```
## brainstorm (upstream-key) -- 3 upstream changes (2 skipped by decisions, 1 to review)

### Skipped (matches prior decisions):
- [bs-002] Added visual companion prompt text -> skipped (we removed visual companion)

### For your review:
1. **New section: "Foo Bar"**
   [show the relevant diff hunk]
   -> Accept into local skill? / Reject and record decision?
```

Wait for the user to decide on each change before proceeding.

### Step 5: Apply and record

For accepted changes:
- Apply the change to the local SKILL.md (adapt paths, skill names, and terminology to match local conventions)

For rejected changes:
- Add a new entry to the skill's `decisions` array with a description of what was rejected and why

### Step 6: Update manifest

- For each upstream that was checked, set `last_synced_sha` to the current SHA and `last_synced_date` to today
- Save the updated manifest

Report a summary of what was applied, skipped, and recorded.

## Adding a New Forked Skill

When the user wants to track a new skill from any GitHub repo:

1. Add the upstream to `upstreams` if not already present (fetch current SHA)
2. Add the skill entry to `skills` with `upstream`, `local_path`, `upstream_path`, and empty `decisions`
3. Diff the current upstream file against the local file to catalog existing divergences as initial decisions
4. Save the manifest

## Rules

- **Never auto-apply changes.** Every reviewable change needs user approval.
- **Adapt, don't copy.** When applying accepted changes, translate upstream conventions to local ones (skill names, paths, terminology). Check the existing local skill content for conventions to follow.
- **Preserve local additions.** Never remove content that exists only in local skills.
- **Decision IDs** follow the pattern `{skill-prefix}-{NNN}`. The prefix is derived from the local skill name (e.g. `bs-` for brainstorm, `wp-` for write-plan). Use the next available number.
- **Per-upstream SHA.** Each upstream repo has its own `last_synced_sha`. Updating one upstream does not affect others.

## Example Manifest

```json
{
  "upstreams": {
    "superpowers": {
      "repo": "obra/superpowers",
      "branch": "main",
      "last_synced_sha": "abc123...",
      "last_synced_date": "2026-04-01"
    }
  },
  "skills": {
    "brainstorm": {
      "upstream": "superpowers",
      "local_path": ".claude/skills/brainstorm/SKILL.md",
      "upstream_path": "skills/brainstorming/SKILL.md",
      "decisions": [
        {
          "id": "bs-001",
          "type": "renamed",
          "description": "Skill name 'brainstorming' -> 'brainstorm' to match local convention"
        }
      ]
    }
  }
}
```
