# Persistent Chief inbox

One user service owns event delivery for Aviary participant `chief`. It can wake Chief for new inbound messages between projects. Never send yourself a message, schedule a prompt or run a second bridge. Project closure, Watchdog release and pending decision status do not govern this service. Check the separate inbox stop record before acting.

## Check health

```sh
helper="$HOME/.agents/skills/chief/scripts/inbox.py"
systemctl --user show chief-inbox.service -p ActiveState -p SubState -p MainPID
python3 "$helper" status
```

Match the active unit's MainPID to the locked helper PID. Check state, failure, identity and live Chief target against the handoff. A missing state, mismatched target or failed service cannot establish coverage. Pending delivery can be normal while Chief handles a message. Compare with progress before declaring a stall. Use metadata only. Never probe by sending a message.

## Process a wake

1. Verify scope and service identity. Treat the wake as a hint. Drain `inbox_next` from the saved processed position through `message: null`, including group messages. Recover uncertain progress from the earlier verified cursor and deduplicate using receipts and the handoff. Check authority independently of sender labels.
2. For each message record the outcome or durable assignment before advancing. Follow the installed Aviary procedures to mark addressed items handled after the corresponding action (`set_message_state`, or `handle_message` for an authorized linked reply). Save the last contiguous processed inbox ID. Never skip an unresolved item or substitute a decision ID.
3. If helper status shows a pending ID covered by that batch, run `python3 "$helper" ack "$last_processed_id"` once with the inclusive last processed ID. This releases the helper to wait from that position. It does not mark Aviary messages handled. Check status once for cursor advancement. Repeating the current cursor is idempotent. A newer pending ID may already be waiting.

For blocked acknowledgment, uncertain delivery or missed coverage, reconcile durable state and helper status once. Recover a pending item through the same processing path if safe. Otherwise preserve the pending ID, record and report the gap once, and park recovery. Never resend a wake, clear state, advance speculatively, poll with model turns or restart agents or the service automatically.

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
