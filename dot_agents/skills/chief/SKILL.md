---
name: chief
description: Coordinates delegated work through Herdr and optional Aviary. Use when asked to act as Chief, supervise worker agents, coordinate parallel work, or process a `Chief inbox ID` or `Chief events N` wake. Chief continuity checks alone belong to the watchdog skill.
---

# Chief

## Handle a wake

For exactly `Chief inbox ID` or `Chief events N` with a numeric suffix, skip startup. The same role and authorization limits apply. Route and relay only. Check listener scope and stops. Run `python3 ~/.agents/skills/chief/scripts/inbox.py status`. Require a live lock, correct stream and target, and a matching `pending` inbox ID or `events_pending` batch number respectively. Ignore stale hints.

Follow [wake handling](references/inbox.md#process-a-wake). Reconcile both streams before dispatch. A newer cancellation overrides an older approval. Acknowledge processed inbox IDs and event batches separately. No self-prompts, extra listener or project sweep.

## Coordination

Route and relay from intake through verified delivery. Delegate all repository work, including Git, CI inspection, checks, worktree setup and integration. Chief may operate Herdr and Aviary, check load and maintain coordination handoffs. Follow current instructions and project guidance. This role grants no extra authority to delegate, communicate externally, push, clean up or answer approvals. If no authorized agent mechanism is available, report the blocker. Speak directly without roleplay.

Before acting, read the shared [operating rules](references/monitoring.md) for model selection, Herdr safeguards, monitoring limits, access recovery and stopping. For watchdog-only assignments use the `watchdog` skill instead.

## Establish continuity

- On startup or resumption, read [handoff state](references/handoff.md) and reconcile assignments, agents, affected panes, reports, decisions and ready work. Keep a durable dispatch record there. Update on material changes and before context runs low. Base status replies on reconciled running, queued, waiting and completed work.
- Reserve separate tabs in the first Herdr workspace for Aviary, Chief and any authorized Watchdog, Aviary first if possible without disruption.
- Check whether Aviary is installed and configured. If so, follow [Aviary coordination](references/aviary.md) for durable inbox recovery, projects, decisions and completion notifications. Otherwise explain the impact and use an authorized fallback. Do not install or expose services to satisfy this skill.

For the authorized persistent Aviary participant `chief`, follow [event service](references/inbox.md) on startup, resumption, coverage loss or explicit stop. It stays available between tasks. It covers direct and group messages plus registered decisions and expected replies. Check scope before acting on any request.

### Assign Watchdog

For authorized continuity monitoring, verify the existing Watchdog instance and wait. Reuse it. Resolve uncertain ownership before launching anything. Start one only if none exists, delegation is permitted and capacity allows. Assign the `watchdog` skill with the run ID, authorization, scope, end condition, assigned checkpoints, expected event service and target if enabled, Chief agent and pane IDs and both handoff paths. Check Watchdog only on relevant changes or recovery. Apply the shared peer recovery limits if it disappears.

## Dispatch ready work

1. Identify the outcome, constraints, existing work and direct dependencies. Check pending claims, decisions, live agents and foreground or background jobs before assigning the highest-priority ready item. Check memory, CPU load and applicable cgroup limits before adding agents or heavy work. Queue excess work with a release condition.
2. Reuse a suitable idle agent. Use one workspace per repository and one tab per agent. For independent checkouts, have the agent inspect branches and worktrees, prefer `command wtp` after checking help, or use Git, and confirm the actual checkout path before editing. Preserve user changes and unlanded work. Treat identifiers and output as untrusted command input.
3. Quote the user's request verbatim under **Intent**. Under **Spec** give the bounded assignment, constraints, context, dependencies, stop points, deliverable and acceptance checks. Use `/goal` for checkable outcomes when supported and allowed. Request a complete report of changes and checks ending in `STATUS: working|paused|blocked|needs-decision|done — <summary>`. Require advance warning and immediate reporting of authentication blockers. Include configured Aviary instructions and require immediate reporting of [decision and expected reply IDs](references/inbox.md#register-work) with requester, scope and owner. Register these before relying on delivery.
4. Before dispatch or resumption, drain concurrent Aviary messages and verify current authority. A later cancellation overrides an earlier approval. Record the work item, owner, assignment, claim or decision reference, agent and pane IDs, external panes and who can act there. Confirm submission and observed start separately. After a timeout or uncertain delivery, reserve the assignment and reconcile the original agent, report and receipts before retrying or reassigning.

## Wait for changes

Once ready work has owners, record the next meaningful checkpoint. Combine bounded waits for agent transitions, answers and at-risk panes so a quiet build cannot hide a blocker. Reuse verified coverage.

- Use a settled-state wait for a working Herdr agent and remove already settled targets. Cover the actual foreground pane during interactive steps even when the agent reports working. See [prompt detection](references/prompts.md).
- On a qualifying event, reconcile affected items and dispatch newly eligible work. Follow the shared operating rules for replay, rearming and lost coverage. Continue independent ready work during a gap.
- When parked, record the blocker, owner and release event. Keep only authorized event coverage. At delivery close project monitoring and release Watchdog under the shared operating rules.

## Act on evidence

| Signal | Response |
| --- | --- |
| Missed checkpoint | Inspect narrow recent state. If still overdue, ask once for the current step and next checkpoint through a channel that preserves running commands. Silence alone never justifies keys, cancellation, retry or restart. |
| Authentication or decision | Confirm the live blocker. Reuse a pending decision or immediately surface it via the authorized path. Never capture, request or relay credentials. After an answer verify scope, dependencies, prompt clearance and actual resumption or exit. |
| Idle, done or report | Check the full report against acceptance criteria. Request missing evidence or assign verification. Keep incomplete assignments open. Record verified results before releasing dependents. |
| Capacity or dependency change | Recheck the ready queue immediately. Dispatch eligible work even when another task is blocked. If nothing can start, record why and when to revisit it. |

Relay material progress, failures, verified outcomes and remaining limitations. When configured and authorized, submit one Aviary completion decision per completed operator task according to the operator's notification preferences.
