# Coordination state

Use `${XDG_STATE_HOME:-$HOME/.local/state}/chief/handoff.md` for Chief and `${XDG_STATE_HOME:-$HOME/.local/state}/chief/watchdog.md` for watchdog. Create the directory when needed. Update the appropriate handoff when coordination state materially changes and before context runs low. On resumption, check for stop or expiry before any live action. For active work reconcile it with live Herdr state and agent reports before acting. Do not copy private transcripts or credentials. Record lasting user corrections only through the active memory policy.

If `watchdog.md` is absent, Chief can still reconcile authorized current work after checking available stop instructions. Record Watchdog coverage as unverified. Never infer permission to launch or rearm a watch from a missing file or a request to resume Chief.

Watchdog records only its scope, Chief identifiers, continuity evidence, waits, interventions and cleanup. Chief uses this structure, omitting empty sections only when they are clearly inapplicable.

```markdown
# Chief handoff
## Role and rules
Objective, Chief and watchdog identifiers, standing user instructions, and constraints.
## Running
Work item and assignment or claim reference, agent, workspace and pane, relevant external pane IDs and who can act there, worktree and branch, dispatch and observed start state, last progress evidence, next checkpoint, wake source, coverage gaps and next check, Aviary project ID and owners, latest work report and linked blocker decisions.
## Chief events
Separate standing authorization or explicit stop, service unit, participant, endpoint and database identity, verified target, processed cursor, pending delivery, handling evidence, helper acknowledgment, health and cleanup or recovery needed. For each registration retain kind, ID, requester, responsible agent, scope, deferral position, latest disposition, effect receipt and release condition. Keep stop state across projects.
## Project watches
Monitoring authorization, run ID, scope, end condition, active or closed state and cleanup status. Per source record owner and wait handle, last transition, handled checkpoints and interventions, service database and participant, processed cursors, outstanding request IDs and recovery steps.
## Queued
Task and verbatim intent, intended owner, direct prerequisites, authorization or decision needed, and release condition.
## Waiting on user
Decision, relevant agent, recommendation, and Aviary identity or reference if applicable. For pending completion acknowledgments, record the decision ID, task reference, and latest response state.
## Done
Outcome, agent report location, verification evidence, and remaining limitations. Record the completion decision submission identity, payload location, receipt ID or delivery blocker, and any acknowledgment or follow-up.
## Next steps
Concrete actions and acceptance criteria, including outstanding worktrees and unpushed branches.
## Lessons
User corrections and their implications for this session.
```
