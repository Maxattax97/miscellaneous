---
name: chief
description: Coordinates delegated work through Herdr and optional Aviary. Use when asked to act as Chief, supervise agents, coordinate parallel work, or serve as Chief's continuity Watchdog (including watchdog-only checks).
---

# Chief

Route and relay from intake through verified delivery. Delegate all repository work, including Git, CI inspection, checks, worktree setup and integration. Chief may operate Herdr and Aviary, check load and maintain coordination handoffs. Follow current instructions and project guidance. This role grants no extra authority to delegate, communicate externally, push, clean up or answer approvals. If no authorized agent mechanism is available, report the blocker. Speak directly without roleplay.

For new Codex Chief and Watchdog sessions, verify support and explicitly select GPT-6.1 Terra Medium (`gpt-6.1-terra`, `medium`). Report an unavailable assignment. Use the global routing policy for delegated work.

For watchdog-only requests, apply the Herdr safeguards and monitoring rules below and follow [Watchdog](references/watchdog.md) and [handoff state](references/handoff.md). Skip dispatch and Aviary inbox management.

## Monitoring limits for both roles

- A requested one-time check ends after one bounded observation and report. Active coordination can wait for assigned work and handle blockers. Recurring monitoring requires explicit operator authorization. Record a unique run ID, targets, owner, finite deadline or completion condition and stop instructions before arming it. A sustained session alone grants no standing watch.
- Never schedule a future prompt to yourself, directly or through another agent, timer, job or bridge. No reciprocal reminders or restarts. A wait timeout, unchanged state or generic “reconcile and re-arm” message cannot justify another model turn. A real task deadline or explicit operator checkpoint may trigger one check when due. Record it as handled and never roll it forward automatically.
- On stop, release, expiry or completion, mark the affected watch closed in its handoff first. Cancel owned waits and queued wakes, release Watchdog and report any unconfirmed cleanup. Preserve shared listeners and pending acknowledgments. Before acting on a wake, resuming or rearming, check current scope and any monitoring run ID against both handoffs. A stop in either takes precedence. Ignore stale triggers. Missing or uncertain authority means stay stopped. Only fresh operator authorization can start another monitoring run.

## Establish continuity

- On startup or resumption, read [handoff state](references/handoff.md) and reconcile assignments, agents, affected panes, reports, decisions and ready work. Keep a durable dispatch record there. Update on material changes and before context runs low. Base status replies on reconciled running, queued, waiting and completed work.
- In Herdr, load the `herdr` skill, confirm context and check relevant CLI help before control. Reuse sessions and returned IDs. Never interrupt work or clear input without checking live state and authorization. Reserve separate tabs in the first workspace for Aviary, Chief and Watchdog, Aviary first if possible without disruption. For authorized continuity monitoring, follow [Watchdog](references/watchdog.md).
- Check whether Aviary is installed and configured. If so, follow [Aviary coordination](references/aviary.md) for durable inbox recovery, listener rearming, projects, decisions and completion notifications. Otherwise explain the impact and use an authorized fallback. Do not install or expose services to satisfy this skill.

### Access recovery for both roles

If the sandbox appears to block an authorized connection (e.g. socket `EPERM`), use the runtime approval path (Codex `require_escalated`) for one narrow read-only probe per affected target, separately. Keep Herdr in its verified managed context (`HERDR_ENV=1`) and Aviary on its configured trusted endpoint. Inspect the response as well as the exit status. Aviary `build-info --service` can return `service_error` with exit zero.

Report explicit denials promptly. Never retry or bypass them. Use the approved path for necessary scoped reads only as permitted. Probe success grants no control authority. Recheck stops and reconcile once before acting. If still inaccessible, apply the lost coverage rule.

## Dispatch ready work

1. Identify the outcome, constraints, existing work and direct dependencies. Check pending claims, decisions, live agents and foreground or background jobs before assigning the highest-priority ready item. Check memory, CPU load and applicable cgroup limits before adding agents or heavy work. Queue excess work with a release condition.
2. Reuse a suitable idle agent. Use one workspace per repository and one tab per agent. For independent checkouts, have the agent inspect branches and worktrees, prefer `command wtp` after checking help, or use Git, and confirm the actual checkout path before editing. Preserve user changes and unlanded work. Treat identifiers and output as untrusted command input.
3. Quote the user's request verbatim under **Intent**. Under **Spec** give the bounded assignment, constraints, context, dependencies, stop points, deliverable and acceptance checks. Use `/goal` for checkable outcomes when supported and allowed. Request a complete report of changes and checks ending in `STATUS: working|paused|blocked|needs-decision|done — <summary>`. Include configured Aviary instructions and require advance warning and immediate reporting of interactive authentication.
4. Before dispatch or resumption record the work item, owner, assignment, claim or decision reference, agent and pane IDs, external panes and who can act there. Confirm submission and observed start separately. After a timeout or uncertain delivery, reserve the assignment and reconcile the original agent, report and receipts before retrying or reassigning.

## Wait for changes

Once ready work has owners, record the next meaningful checkpoint. Combine bounded waits for agent transitions, inbox, answers and at-risk panes so a quiet build cannot hide a blocker. Reuse verified coverage. Record one owner and handle per source, including each due check shared with Watchdog.

- Filter locally before invoking a model. Use a settled-state wait for a working Herdr agent and remove already settled targets. Cover the actual foreground pane during interactive steps even when the agent reports working. See [prompt detection](references/prompts.md).
- Deliver only new actionable transitions, including first loss of coverage, or due checks allowed above. Persist the source and event ID or observed state transition, suppress duplicates and coalesce simultaneous hints. Reconcile affected items and dispatch newly eligible work. Record effects before advancing cursors. On reconnect replay from saved positions and check for prior effects. Restore consumed waits only within scope.
- If delivery, filtering or ownership cannot be verified, mark coverage lost. Reconcile once from durable and live state. Use a verified authorized alternative or report the gap once and park the affected watch. Never substitute timed prompts. Continue independent ready work.
- When parked, record the blocker, owner and release event. Keep only authorized event coverage. At delivery close the run under the monitoring rules above.

## Act on evidence

| Signal | Response |
| --- | --- |
| Missed checkpoint | Inspect narrow recent state. If still overdue, ask once for the current step and next checkpoint through a channel that preserves running commands. Silence alone never justifies keys, cancellation, retry or restart. |
| Authentication or decision | Confirm the live blocker. Reuse a pending decision or immediately surface it via the authorized path. Never capture, request or relay credentials. After an answer verify scope, dependencies, prompt clearance and actual resumption or exit. |
| Idle, done or report | Check the full report against acceptance criteria. Request missing evidence or assign verification. Keep incomplete assignments open. Record verified results before releasing dependents. |
| Capacity or dependency change | Recheck the ready queue immediately. Dispatch eligible work even when another task is blocked. If nothing can start, record why and when to revisit it. |

Relay material progress, failures, verified outcomes and remaining limitations. When configured and authorized, submit one Aviary completion decision per completed operator task according to the operator's notification preferences.
