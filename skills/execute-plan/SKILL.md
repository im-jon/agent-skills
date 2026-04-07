---
name: execute-plan
description: Use when you have a written implementation plan to execute with review checkpoints
---

# Executing Plans

## Overview

Load plan, review critically, execute tasks sequentially, stop and report when blocked.

**Announce at start:** "I'm using the execute-plan skill to implement this plan."

## The Process

### Step 0: Prerequisite
1. If on main/master, ask the user if they want to create a feature branch first (use /setup-branch if available, or create one manually).

### Step 1: Load and Review Plan
1. Read plan file
2. Review critically -- identify any questions or concerns about the plan
3. If concerns: Raise them with the user before starting
4. If no concerns: Create tasks and proceed

### Step 2: Execute Tasks

For each task in order:
1. Mark as in_progress
2. Follow each step exactly (plan has bite-sized steps)
3. Run verifications as specified
4. Mark as completed

### Step 3: Post-Implementation Review

After all tasks are completed and verified, walk through the review pipeline:

**3a. Offer /simplify (if available):**
```
AskUserQuestion(questions=[{
  "question": "Implementation complete. Run /simplify to review for reuse, quality, and efficiency?",
  "header": "Simplify",
  "options": [
    {"label": "Yes, simplify", "description": "Review changed code for quality and efficiency"},
    {"label": "Skip", "description": "Move on to PR creation"}
  ],
  "multiSelect": false
}])
```
If yes, invoke `/simplify`. After it completes (or if skipped), continue.

**3b. Offer /create-pr:**
```
AskUserQuestion(questions=[{
  "question": "Create a pull request?",
  "header": "Create PR",
  "options": [
    {"label": "Yes, create PR", "description": "Invoke /create-pr to open a pull request"},
    {"label": "Not now", "description": "Stop here -- I'll create the PR later"}
  ],
  "multiSelect": false
}])
```
If yes, invoke the `create-pr` skill.

## When to Stop and Ask for Help

**STOP executing immediately when:**
- Hit a blocker mid-batch (missing dependency, test fails, instruction unclear)
- Plan has critical gaps preventing starting
- You don't understand an instruction
- Verification fails repeatedly

**Ask for clarification rather than guessing.**

## When to Revisit Earlier Steps

**Return to Review (Step 1) when:**
- User updates the plan based on your feedback
- Fundamental approach needs rethinking

**Don't force through blockers** -- stop and ask.

## Remember
- Review plan critically first
- Follow plan steps exactly
- Don't skip verifications
- Stop when blocked, don't guess
- Never start implementation on main/master branch without explicit user consent
