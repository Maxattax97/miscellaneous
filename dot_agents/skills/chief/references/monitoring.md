# Chief and Watchdog operating rules

Only when launching a new Codex Chief or Watchdog session, the launcher verifies support and explicitly selects GPT-6.1 Terra Medium (`gpt-6.1-terra`, `medium`). Report unavailability without substitution. Use the global routing policy for other delegated work.

Resume an existing session in place, including after a context reset. No launch check is required. A reliable current-session status line, runtime model information or operator confirmation suffices. Never inspect private transcripts. Unknown model details, generic identity, configured defaults or inability to switch models are no reason to refuse, restart or demand a new session. Report a confirmed mismatch under the routing policy. Never claim to switch the running model.

In Herdr, load the `herdr` skill, confirm context and check relevant CLI help before control. Reuse sessions and returned IDs. Never interrupt work or clear input without checking live state and authorization. Never capture, request or relay credentials.

## Scope and stopping

The approved event-driven `chief` listener for messages, registered decisions and expected replies is independent of project monitoring. It remains armed until an explicit Chief or listener stop, including between projects and after Watchdog release. A listener stop alone does not cancel assigned work. An explicit Chief stop closes both. The following run limits govern task monitoring. Event delivery never renews a run or authorizes general monitoring.

- A requested one-time check ends after one bounded observation and report. During active coordination, Chief can wait for assigned work and handle blockers. Recurring monitoring requires explicit operator authorization. Record a unique run ID, targets, owner, finite deadline or completion condition and stop instructions before arming it. A sustained session alone grants no standing watch.
- Never schedule a future prompt to yourself, directly or through another agent, timer, job or bridge. No reciprocal reminders or restarts. A wait timeout, unchanged state or generic “reconcile and re-arm” message cannot justify another model turn. A real task deadline or explicit operator checkpoint may trigger one check when due. Record it as handled and never roll it forward automatically.
- On stop, release, expiry or completion, mark the affected watch closed in its handoff first. Cancel owned waits and queued wakes and report any unconfirmed cleanup. Chief releases Watchdog. Preserve shared listeners and pending acknowledgments. Before acting on a wake, resuming or rearming, check current scope and any monitoring run ID against both handoff paths. A stop in either takes precedence for the affected scope. Ignore stale triggers. Missing or uncertain monitoring authority means the watch stays stopped. Only fresh operator authorization can start another monitoring run.

## Events and lost coverage

Record one owner and wait handle per source, including each due check. Filter locally before invoking a model. Deliver only new actionable transitions, including first loss of coverage, or due checks allowed above. Persist the source and event ID or observed state transition, suppress duplicates and coalesce simultaneous hints. Reconcile affected items. Record effects before advancing cursors. On reconnect replay from saved positions and check for prior effects. Restore consumed waits only within scope.

If delivery, filtering or ownership cannot be verified, mark coverage lost. Reconcile once from durable and live state. Use a verified authorized alternative or report the gap once and park the affected watch. Never substitute timed prompts.

Each role saves its own handoff. For a missing peer or failed recovery, record the gap and escalate once. Neither role automatically relaunches the other. Require explicit operator direction for recovery and verify the original instance is gone before replacement.

## Access recovery

If the sandbox appears to block an authorized connection (e.g. socket `EPERM`), use the runtime approval path (Codex `require_escalated`) for one narrow read-only probe per affected target, separately. Keep Herdr in its verified managed context (`HERDR_ENV=1`) and Aviary on its configured trusted endpoint. Inspect the response as well as the exit status. Aviary `build-info --service` can return `service_error` with exit zero.

Report explicit denials promptly. Never retry or bypass them. Use the approved path for necessary scoped reads only as permitted. Probe success grants no control authority. Recheck stops and reconcile once before acting. If still inaccessible, apply the lost coverage rule above without repeating reconciliation.
