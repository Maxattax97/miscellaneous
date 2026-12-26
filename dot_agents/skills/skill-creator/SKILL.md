---
name: skill-creator
description: Creates, revises and reviews agent skills across providers. Use to fix missed or unwanted invocations and unreliable or costly skill runs.
---

# Skill creator

## Define success

Infer the workflow, executor, inputs, output and authority from the request, examples and corrections. For revisions, inspect the skill, resources and callers. Separate two questions.

- **Discovery.** Which realistic request should select the skill without naming it? Pair it with a near miss. “Make the watchdog skill cheaper while idle” calls for this skill. “Run the watchdog skill” does not.
- **Execution.** What actions, evidence and stopping point show success on the normal path and after a consequential failure? Identify forbidden side effects.

## Choose how to reach the skill

Check host limits and preserve supported metadata. Portable skills use `short-name/SKILL.md` with a matching YAML `name` and brief third-person `description`. When names collide, use an explicit path in callers and verify which file loads.

- **Automatic selection.** Lead descriptions and links with familiar task language. Give one trigger per distinct use. Sharpen missed triggers before moving material inline.
- **Manual selection.** Where supported, reserve manual-only skills for choices the user owns. Summarize each for humans. A guide can recommend commands when the list grows.
- **Shared material.** Link directly to common references. Create a separate skill only when independent invocation justifies another always-visible description.

## Write the workflow

Order shared steps and give each a checkable finish that covers its scope, such as “account for every changed field in the migration map.” If agents rush ahead, tighten the check before considering a fresh-context handoff.

State the default action, exceptions and reasons for surprising constraints. Pair prohibitions with safe alternatives. Leave judgment open where several outcomes work.

- **Fragile actions.** Specify preconditions, intermediate checks and recovery. Bound retries. If a submission times out, confirm its status before resubmitting. Stop if the outcome remains unknown.
- **Ongoing work.** Assign one owner per check. Define wake signals, actionable changes, missed-event recovery and termination. Prefer waits that consume no idle model turns.
- **Resources.** Link optional branches from the entrypoint using relative paths and clear read conditions. Index long references. Put templates in assets. Bundle repeated deterministic work in tested helpers with usage, dependencies, inputs, outputs and failure handling.

Keep each rule beside its caveats in one place. Replace restatements with consistent terms. Leave cheap lookups to live configuration or tool help. Delete stale advice and sentences that change no behavior. Test uncertain cuts.

## Verify and refine

Validate metadata, links, dependencies and changed helpers. Walk through small edits. For consequential changes, compare the previous skill or unaided baseline against the revision in fresh contexts where possible. Hold fixtures, host and model constant. Favor the least capable supported executor.

- Test discovery against competing descriptions. Track misses and false positives separately. Explicit invocation tests execution alone.
- Check loaded resources and observed behavior against the expected outcomes. Use assertions for objective results and user feedback on actual outputs for subjective qualities.
- For cost issues, compare typical and idle or retry paths using safe fixtures or authorized metrics. Measure turns, context reads, tool output and duplicated work. Keep private transcripts, prompts and secrets out of diagnostics.

Fix the underlying decision and rerun affected cases. After repeated tuning, try a fresh scenario. Distinguish observed results, inspection and remaining gaps.
