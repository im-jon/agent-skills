---
name: write-plan
description: Use when you have a spec or requirements for a multi-step task, before touching code
---

# Writing Plans

## Overview

Write comprehensive implementation plans assuming the engineer has zero context for the codebase and questionable taste. Document everything they need to know: which files to touch for each task, code, testing, docs they might need to check, how to test it. Give them the whole plan as bite-sized tasks.

**Announce at start:** "I'm using the write-plan skill to create the implementation plan."

**Save plans to:** `.claude/plans/implementation/YYYY-MM-DD-<feature-name>.md`

## Bite-Sized Task Granularity

**Each step is one focused action:**
- "Write the code" - step
- "Write the tests" - step
- "Run the tests and make sure they pass" - step

## Plan Document Header

**Every plan MUST start with this header:**

```markdown
# [Feature Name] Implementation Plan

> **For Claude:** REQUIRED SKILL: Use execute-plan to implement this plan task-by-task.

**Goal:** [One sentence describing what this builds]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

---
```

## Task Structure

````markdown
### Task N: [Component Name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Step 1: Write minimal implementation**

```python
def function(input):
    return expected
```

**Step 2: Write tests for implementation**

```python
def test_function(input):
    assert ...
```
````

## No Placeholders

Every step must contain the actual content an engineer needs. These are **plan failures** -- never write them:
- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases"
- "Write tests for the above" (without actual test code)
- "Similar to Task N" (repeat the code -- the engineer may be reading tasks out of order)
- Steps that describe what to do without showing how (code blocks required for code steps)
- References to types, functions, or methods not defined in any task

## Specs and ADR Tasks

Design docs often contain **Specs** and **ADR** sections. When they do, the plan **must** include tasks that write those to files on disk. If the design doc has neither, skip this section.

**Before creating new files, check what already exists.** Look for existing spec or ADR files in the project that cover the same area. If an existing file is the right home for the new content, the task should update that file rather than create a new one.

**Scan the design doc for these sections:**
- **Specs / Requirements / Acceptance Criteria** -- look for a `### Spec files` block listing **Create** and **Update** actions with paths. Each line becomes a task whose deliverable is that spec **file** (markdown) written to the repo. If the design doc has no `Spec files` block but does have requirements/acceptance criteria, check the project's existing spec files yourself and create the task anyway -- default to the project's `docs/specs/` directory. If the design doc suggests using `/spec-expert`, mention that in the task.
- **ADR** -- create a task whose deliverable is an ADR **file** written to the repo. Use the path suggested in the design doc; if none is given, default to the project's `docs/adr/` directory. The task must include the full ADR content (context, decision, alternatives, consequences) -- not a placeholder.

**Common mistake -- do not make it:** Implementing the requirements in code and tests is NOT the same as writing a spec file. Even if every acceptance criterion appears in a test, the plan still needs a task that writes the spec document. Tests verify behavior; the spec records intent. Both must exist.

**Where to place these tasks:**
- **Specs** -> early in the plan (before implementation tasks), so the spec exists before code is written
- **ADR** -> early in the plan (right after or alongside specs), since the decision should be recorded before implementation begins

**Documentation updates:**
- Check the project's `/docs` folder (and any other doc directories) for existing documentation that may need updating as a result of the feature -- READMEs, guides, API docs, onboarding docs, etc. If something will become stale or incomplete after implementation, add a task to update it.

**These are real tasks** -- they follow the same rules as code tasks: exact file paths, complete content (the actual markdown to write), no placeholders.

## Remember
- Exact file paths always
- Complete code in every step -- if a step changes code, show the code
- Exact commands with expected output
- DRY, YAGNI, POLA, SOLID

## Self-Review

After writing the complete plan, look at the design doc with fresh eyes and check the plan against it. This is a checklist you run yourself -- not a subagent dispatch.

**1. Spec coverage:** Skim each section/requirement in the spec. Can you point to a task that implements it? List any gaps.

**2. Specs & ADR tasks:** Does the design doc have Specs, Requirements, Acceptance Criteria, or ADR sections? If yes, verify the plan has a task that **writes a file** for each one (not just tests that cover the criteria -- the file itself must be a deliverable). If missing, add the task.

**3. Placeholder scan:** Search your plan for red flags -- any of the patterns from the "No Placeholders" section above. Fix them.

**4. Type consistency:** Do the types, method signatures, and property names you used in later tasks match what you defined in earlier tasks? A function called `clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

If you find issues, fix them inline. No need to re-review -- just fix and move on. If you find a spec requirement with no task, add the task.

## Execution Handoff

After saving the plan, use the native `AskUserQuestion` tool to offer execution:

```
AskUserQuestion(questions=[{
  "question": "Plan written. Start executing it now?",
  "header": "Execute",
  "options": [
    {"label": "Yes, execute plan", "description": "Invoke /execute-plan to implement task-by-task with review checkpoints"},
    {"label": "Not now", "description": "Stop here -- I'll execute later"}
  ],
  "multiSelect": false
}])
```

If yes, invoke the `execute-plan` skill.
