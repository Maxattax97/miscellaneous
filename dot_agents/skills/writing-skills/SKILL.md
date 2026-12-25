---
name: writing-skills
description: Creates, reviews, and improves reusable agent skills and their supporting resources. Use for skill authoring, discovery problems, or costly or unreliable skill behavior. Running an existing skill alone does not require this workflow.
---

# Writing skills

Use the provider's top-tier planning model for skill authorship and substantive review. Follow the active routing policy for model selection and delegation. In this environment Codex requires GPT-6.3 Astra Medium (`gpt-6.3-astra`, `medium`). Verify availability before launching an author. If the assignment is unavailable, report the limitation. Instructions cannot switch a running session. Keep this authoring requirement separate from model choices for running the finished skill.

## Start with behavior

1. Identify who will use the skill, which requests should select it, the observable outcome, and the limits on authority. For revisions, inspect the current instructions, resources and callers before removing behavior.
2. Separate discovery from execution. For discovery, pair a realistic request that implies the skill without naming it with a near miss that shares its vocabulary but needs a different action. For example, “revise the watchdog skill” should select this workflow and “run the watchdog skill” should bypass it. For execution, define observable success on the normal path and a consequential failure or recovery path. Include any action that must never occur.
3. Locate the decision that needs help. For a cost complaint, examine an ordinary run and an idle or retry path using safe fixtures or authorized metrics. Count repeated model turns, context reads, tool output and duplicated work across agents. Keep private transcripts, prompts and secrets out of diagnostics.

## Write for discovery and execution

- Follow the target format. For a portable file skill, use `short-action-name/SKILL.md` with YAML `name` matching the directory and a brief third-person `description`. Include what the skill does and recognizable triggers. Preserve supported metadata. Check the host's naming and size limits.
- Keep the shared path and essential constraints in the entrypoint. Remove background a capable agent already knows. Give one default approach and the conditions that change it. Use consistent terms, relative paths with forward slashes, and capability checks for changing environments.
- Link substantial conditional instructions directly from the entrypoint and say when to read each file. Keep each rule in one place. Index long references. Put templates and other output materials in assets. Avoid extra files for a simple workflow.
- Leave judgment open where several outcomes work. For fragile steps, specify preconditions, order, observable checks and recovery. Use a small input/output example to resolve ambiguity. For complex changes, validate an intermediate result before applying it and explain which failure should stop the process.
- Use tested helpers for repeated deterministic work. Document dependencies, inputs, output and failure handling. Say when to execute a helper and when to inspect its source. Keep provider-specific commands isolated unless the skill targets that provider.
- For ongoing work, assign one owner per check. Define what wakes the agent, what changes require action, how to recover missed events and when to stop. Prefer a wait or change signal that consumes no model turns while idle. Bound retries and reconcile uncertain side effects before repeating them.

## Check the result

Validate metadata, links, dependencies and changed helpers locally. For a small edit, a focused check and case walkthrough may suffice. Isolate side effects with fixtures. For consequential or uncertain behavior, compare against the prior version (or no skill for new work) using the same inputs, model, host and starting state in separate clean contexts where available. Prioritize the least capable supported executor.

- Check discovery against the available descriptions. Record misses and unwanted selections separately. Explicit invocation can test execution alone.
- Check loaded resources, actions, returned evidence and stopping point against the expected outcome. Use verifiable assertions for objective behavior and inspect actual outputs alongside user feedback for qualities like clarity. Compare measured turns, tokens or elapsed time where relevant. A shorter file alone does not establish lower runtime cost.
- Fix the underlying decision and explain why it matters. Rerun affected cases. When tuning repeatedly, reserve a fresh scenario or phrasing for a final check against overfitting. Report observed results, inspection-only conclusions and remaining gaps separately.
