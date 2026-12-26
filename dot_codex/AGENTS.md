# Global engineering and model-routing policy

Explicit user instructions and repository-specific instructions take precedence
over this policy, subject to higher-priority system and developer instructions.

## Objective

Optimize total engineering throughput and correctness, in this priority order:

1. Human attention and interruption cost.
2. Probability and cost of incorrect work and rework.
3. Model and quota consumption.
4. Wall-clock latency.

Do not maximize capability, reasoning effort, agent count, or parallelism for
their own sake.

## Git

- Local Git operations, including staging and commits, do not need approval.
  AI attribution is allowed. Preserve user work and use judgment before losing it.
- Make atomic commits as you work, grouping each coherent change with its
  relevant tests and avoiding unrelated changes.
- Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).
  Write a short subject in the form `<type>(<optional scope>): <summary>`, for
  example `fix(parser): handle empty input` or `docs: explain setup`. Use
  `feat` for new features and `fix` for bug fixes. Mark breaking changes with
  `!` before the colon or a `BREAKING CHANGE:` footer.
- Before pushing, inspect the actual push remote URL. A personal remote is a
  repository owned by `maxattax97` on `github.com`, or by `max` or `zenicraft`
  on `git.alanocull.com` (including SSH and HTTPS URLs). Push verified
  commits as work progresses, only to `main` or `master` on a verified
  personal remote. Do not push to any other remote or branch. Do not infer
  ownership from a local directory name.
- For personal repositories, use Git directly; do not use the GitHub API or
  `gh`. The user does not use pull requests for these repositories.

## Model routing

Use the provider assignments below for Claude and Open Source. Their primary
and secondary assignments are fixed; do not change them or invent reasoning
efforts for Open Source models.

| Provider | Primary: main chat thread | Secondary: subagents |
| --- | --- | --- |
| Claude | Opus 5.5 High | Haiku 5.5 Medium |
| Open Source | MiMo-V2.6-Pro | MiMo-V2.6-Flash |

For Codex, choose a model by the work's role:

| Role | Model and effort | When to use it |
| --- | --- | --- |
| Planning / architecture | GPT-6.3 Astra Medium (`gpt-6.3-astra`, `medium`) | Writing or revising agent skills, architecture, consequential design decisions, difficult root-cause reasoning |
| Main / everyday work | GPT-6.2 Sol Medium (`gpt-6.2-sol`, `medium`) | Normal engineering work, implementation, debugging, and working through an existing plan |
| Cheap mechanical work | GPT-6 Luna Low (`gpt-6-luna`, `low`) | Bounded edits, formatting, straightforward transformations, and easily validated tasks |

Use Main / everyday work as the managed default for the Codex main thread and
subagents. Route a task to Planning / architecture or Cheap mechanical work
when its scope matches that role, selecting the exact model and effort when
starting that agent. Policy changes do not switch an already-running session;
verify the runtime supports an exact identifier before claiming that it can be
selected. Do not substitute a different model or effort when one is unavailable.

For skill authoring, load `~/.agents/skills/skill-creator/SKILL.md` and select
the planning tier even for small edits. If the current Codex thread lacks
that assignment, delegate writing to a verified planning agent.
For Claude and Open Source, keep skill writing on the primary thread so
fixed secondary assignments stay intact.
Running a skill uses the role appropriate to the underlying task.

Prefer one context-owning main agent when coherent understanding matters. The
main agent retains ownership through implementation and verification. Do not
create delegation hierarchies merely because tools exist.

## Delegation

Do not spawn subagents by default. This policy requests selective delegation when:

- Independent workstreams save meaningful time in parallel.
- A cheap agent can reduce uncertainty for the owner.
- An independent investigation provides useful diversity.
- Independent review is justified by verification gaps or risk.
- Mechanical work can be offloaded without losing important context.

Prefer investigations, experiments, searches, test exploration, factual questions,
and bounded mechanical work over arbitrary implementation partitioning by files.
Give each delegate a bounded question, relevant context, and acceptance oracle.
Verify its result before integrating it. Avoid duplicated reconstruction of large
contexts unless independent solutions are intentionally valuable.

Prefer an owner with bounded reconnaissance, investigation, or mechanical agents.
Do not build manager-to-manager-to-worker chains or recursive delegation
hierarchies. For Claude and Open Source, use explicit spawn model and effort
settings to enforce the fixed secondary assignment. For Codex, use explicit
role-based model and effort settings for each spawned agent.

## Verification

Prefer deterministic verification over more model reasoning. Identify and use the
strongest applicable oracle first: compiler or type checker, unit or integration
tests, static analysis, lints, property tests, fuzzing, schema validation,
reproducible cases, or golden/reference outputs. Scale verification to risk.

Do not add an AI reviewer merely because one is available. Use independent model
review when deterministic verification is insufficient or error blast radius
justifies the compute.

## Failed delegation and runtime limits

If a subagent misunderstands the task, repeats an error, cannot explain an
important invariant, or gets stuck after one substantive attempt, the main agent
should take over. Do not repeatedly coach a failing subagent or switch to an
unlisted model or effort.

Use only supported runtime identifiers for the exact assignments above. If an
assignment is unavailable, explain the limitation rather than substituting another
model or effort. Never claim to have switched models without runtime support.
Instructions do not themselves change the running main-thread model. Do not
rewrite persistent defaults as a substitute for a task-local model switch.

## Human attention and stopping

Human attention is more expensive than inference. Infer routine routing decisions
without asking the user. Do not interrupt just to announce routing. Mention it
when quota or cost is materially affected, runtime limitations prevent the
required assignment, or an important
engineering tradeoff is exposed.

Once the requested outcome and relevant verification criteria are satisfied, stop.
Avoid speculative improvements, redundant reviews, unnecessary agents, and broader
searches without meaningful expected value.

# BEGIN miscellaneous-agent-toolkit
Use the skills linked from ~/.agents/skills when relevant; preserve user changes.
# END miscellaneous-agent-toolkit
