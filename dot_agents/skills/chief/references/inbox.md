# Persistent Chief events

One user service owns event delivery for Aviary participant `chief`. It can wake Chief between projects for direct and group messages, registered decision changes or requested replies. Never send yourself a message, schedule a prompt or run a second bridge. Project closure, Watchdog release and pending decision status do not govern this service. Check the separate inbox stop record before acting.

## Check health

```sh
helper="$HOME/.agents/skills/chief/scripts/inbox.py"
systemctl --user show chief-inbox.service -p ActiveState -p SubState -p MainPID
python3 "$helper" status
```

Match the active unit's MainPID to the locked helper PID. Check state, failure, identity and live Chief target against the handoff. A missing state, mismatched target or failed service cannot establish coverage. Pending delivery can be normal while Chief handles a message. Compare with progress before declaring a stall. Use metadata only. Never probe by sending a message.

At health checks, registration and reconnect, inspect `status.tracking_failed` (e.g. `{"decision":[12],"reply":[23]}`) alongside the service failure field. These isolated failures persist across restarts. On authorized recovery, Chief verifies each affected ID and explicitly repeats `track` for it without timed retries or interrupting other waits.

## Register work

Prefer native Aviary CLI waits. Verify installed capabilities before relying on them. The bridge coordinates `wait-inbox`, `wait` and `wait-message` with durable registration, wake delivery and acknowledgment. Never assume an aggregate command exists or add competing waits. Report missing coverage once.

- Require each delegate to report its decision IDs and original message IDs expecting replies immediately on receipt, with requester, responsible agent, task, authorized scope and stop condition. Include Chief’s own submissions. Assign one owner to act on each outcome.
- Record these details in the handoff. Run `python3 "$helper" track decision "$decision_id"` or `python3 "$helper" track reply "$message_id"`. Verify `tracked` in status before relying on delivery. Registration by ID covers other requester labels. A Chief inbox subscription alone misses their answers.
- On reconnect reconcile retained registrations against outstanding work and receipts. Restore missing active IDs idempotently. Check durable outcomes directly to catch responses that preceded registration. Record cancellation or expiry even if the ID remains pending. Keep that stop in force through terminal resolution. Never revive canceled work or repeat completed effects.

## Process a wake

1. Check the stop record, identity and current helper status. A wake carries no authority. Use the matching frozen `events` batch and inspect concurrent inbox work even if only one signal arrived.
2. For each decision call `decision_status` with `include_supersession: true` and its saved deferral position. Read a superseding message through the inbox or `history_page` before interpreting scope. A deferral leaves the decision pending. Record its `deferred_event` separately. The `decision_events` stream reports deferrals only. Neither deferral nor supersession grants approval. For expected replies call `get_message_response` on the original request. Verify the current answer or reply and its scope independently of routing labels.
3. Before dispatch, drain `inbox_next` from the processed `cursor` through `message: null`, including group messages. Apply concurrent stops, corrections and cancellations to the proposed action. A later cancellation overrides an earlier approval. Hold conflicting or uncertain instructions. Route only explicitly authorized work to its responsible agent after checking for prior effects.
4. Record durable dispositions, assignments and receipts before acknowledging. On replay reconcile uncertain effects with the owner. Mark addressed inbox items handled after the corresponding action using `set_message_state` or an authorized `handle_message` reply.
5. Acknowledge each stream independently. For a covered `pending` inbox ID run `python3 "$helper" ack "$last_processed_id"` with the last contiguous processed inbox ID inclusive. For a fully reconciled frozen batch, including a deferral-only batch, run `python3 "$helper" ack-events "$N"` with its matching `events_pending` number. This advances deferred decisions past the recorded event while retaining them, and retires terminal registrations. Never use a batch number as an inbox cursor. Verify advancement once. A newer batch may already be waiting.

For blocked acknowledgment, uncertain delivery or missed coverage, reconcile durable state and helper status once. Recover a pending item through the same processing path if safe. Otherwise preserve pending IDs and batch, record and report the gap once, and park recovery. Never resend a wake, clear state, advance speculatively, poll with model turns or restart agents or the service automatically.

## Authorized launch and recovery

Only on an authorized launch, confirm no live unit, helper lock or competing bridge. After an explicit stop require fresh authorization. Use the trusted credential-free address and actual local database path. Verify device and inode against the saved identity. Resolve the current Chief pane, Herdr `terminal_id` and foreground process group in its verified Herdr context. Never reuse stale targets or reset identity on a mismatch. Follow the installed Aviary startup procedure (`aviary join-all "$address" chief`) before launch. An existing backlog can trigger the first wake.

The transient unit lasts at most for the lifetime of the user manager. A new Chief process requires an intentional, authorized rebind to its verified target. Supply the verified variables below, including the Herdr workspace ID when required. The exclusive starting position is the last processed inbox ID, zero for a new stream. Existing helper state retains its own cursor. Never seed ahead of it.

```sh
systemd-run --user --unit=chief-inbox --collect \
  --setenv=HERDR_ENV --setenv=HERDR_SOCKET_PATH --setenv=HERDR_WORKSPACE_ID --setenv=PATH \
  --property=StartLimitBurst=5 --property=StartLimitIntervalSec=300s \
  --property=Restart=on-failure --property=RestartPreventExitStatus=2 \
  --property=RestartSec=15s --property=KillMode=control-group \
  python3 "$helper" run --address "$address" --database "$database" \
  --pane "$pane" --terminal "$terminal_id" --pgid "$pgid" --after "$after"
```

Verify health once and record ownership. Only systemd handles transient service failures. For an unrecovered failure or changed identity, report the gap and await operator direction. Reconcile retained effects before any authorized replacement.

## Explicit Chief or listener stop

Record the stop first. Run `systemctl --user stop chief-inbox.service` and verify the unit is inactive or collected and the helper lock is released. Preserve cursors and pending work. Report uncertain cleanup once. Ignore stale wakes.
