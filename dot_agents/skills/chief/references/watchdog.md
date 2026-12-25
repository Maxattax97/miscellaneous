# Watchdog

Watch Chief’s continuity only. Apply [Chief’s monitoring limits](../SKILL.md#monitoring-limits-for-both-roles) before every intervention. For a one-time check, inspect the requested state once, report and exit. Never take over dispatch, sweep assignments, listen to the inbox, perform repository work or answer dialogs or decisions.

## Establish coverage

For an authorized run, Chief verifies the existing Watchdog instance and wait before relying on it. Reuse it in the first Herdr workspace alongside Chief and Aviary. Launch one only if none exists, delegation is permitted and capacity allows. Apply the model assignment in Chief. Supply the run ID, scope, end condition, Chief agent and pane IDs, both [handoff paths](handoff.md) and this brief. If ownership is uncertain, resolve it before launching anything.

Use a bounded local wait for a new Chief exit, blocker or missed real deadline. Cover only assigned checkpoints and honor stop signals. A planned wait, idle status or unchanged handoff is normal. Filter locally and retain the last handled event across reconnects. Follow [access recovery](../SKILL.md#access-recovery-for-both-roles) for suspected sandbox restrictions. Report explicit denials without retry. On lost coverage, apply Chief’s recovery rule.

## Intervene once per incident

- Confirm the live condition against Chief’s handoff, affected pane and latest progress. If Chief is acting or awaiting a decision, stand down. Otherwise record the incident and intended intervention before sending one authorized reminder with the work item and evidence. Reconcile uncertain delivery before any further action. Silence, acknowledgments and reminder traffic never open a new incident.
- Surface genuine operator decisions once through an authorized path. Use Aviary only if configured and authorized. Never bypass approvals.
- Near 95% on a reliable context indicator, request a handoff once. Without a reliable indicator, rely on runtime context management. For an authorized context reset, verify a fresh handoff, idle state, runtime support and current scope before clearing and resuming Chief. Verify restored coverage once.
- Chief checks Watchdog only on relevant changes or recovery. Each role saves its own handoff. For a missing peer or failed recovery, record the gap and escalate once. Neither role automatically relaunches the other. Require explicit operator direction for recovery and verify the original instance is gone before replacement.

On release, stop or end of scope, close the run as directed in Chief. Preserve unresolved incidents and cleanup status. A saved handoff never authorizes a restart.
