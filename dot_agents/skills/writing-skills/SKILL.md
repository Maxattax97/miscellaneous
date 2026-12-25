---
name: writing-skills
description: Creates, reviews, and improves reusable agent skills and their supporting resources. Use for skill authoring, discovery problems, or costly or unreliable skill behavior. Running an existing skill alone does not require this workflow.
---

# Writing skills

Use the provider's top-tier planning model for skill authorship and substantive review. Follow the active routing policy for model selection and delegation. In this environment Codex requires GPT-6.3 Astra Medium (`gpt-6.3-astra`, `medium`). Verify availability before launching an author. If the assignment is unavailable, report the limitation. Instructions cannot switch a running session. Keep this authoring requirement separate from model choices for running the finished skill.

## Start with behavior

1. Identify who will use the skill, which requests should select it, the observable outcome, and the limits on authority. For revisions, inspect the current instructions, resources and callers before removing behavior.
2. Pick realistic cases before editing. Include a normal request, a nearby request that should bypass the skill, and a failure or recovery case where mistakes matter. Write down what would count as success. Use existing examples or safe fixtures and establish the current behavior where practical.
3. Locate the decision that needs help. For a cost complaint, trace one ordinary run and one idle or retry path. Count repeated model turns, context reads, tool output and duplicated work across agents. Distinguish measured usage from suspected causes.

## Write for discovery and execution

- Follow the target format. For a portable file skill, use `short-action-name/SKILL.md` with YAML `name` matching the directory and a brief third-person `description`. Include what the skill does and recognizable triggers. Preserve supported metadata. Check the host's naming and size limits.
- Keep the shared path and essential constraints in the entrypoint. Remove background a capable agent already knows. Give one default approach and the conditions that change it. Use consistent terms, relative paths with forward slashes, and capability checks for changing environments.
- Link substantial conditional instructions directly from the entrypoint and say when to read each file. Keep each rule in one place. Index long references. Put templates and other output materials in assets. Avoid extra files for a simple workflow.
- Leave judgment open where several outcomes work. For fragile steps, specify preconditions, order, observable checks and recovery. Use a small input/output example to resolve ambiguity. For complex changes, validate an intermediate result before applying it and explain which failure should stop the process.
- Use tested helpers for repeated deterministic work. Document dependencies, inputs, output and failure handling. Say when to execute a helper and when to inspect its source. Keep provider-specific commands isolated unless the skill targets that provider.
- For ongoing work, assign one owner per check. Define what wakes the agent, what changes require action, how to recover missed events and when to stop. Prefer a wait or change signal that consumes no model turns while idle. Bound retries and reconcile uncertain side effects before repeating them.

## Check the result

Validate metadata, links, dependencies and changed helpers using available local checks. Exercise the cases in a clean context where possible. Observe selection, which resources load, actions taken, evidence returned and where the agent stops. Test intended models and hosts when available, especially the least capable supported executor. Use isolated fixtures for actions with side effects.

Compare outcomes and costs with the baseline. Correct specific failures and rerun affected cases. Report what was exercised, what was only inspected and what remains unverified. A shorter file alone does not establish lower runtime cost.
