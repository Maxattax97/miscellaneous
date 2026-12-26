"""One supervised Chief inbox listener. Exit 1 for transient loss, 2 for intervention."""

import argparse
import fcntl
import json
import os
import selectors
import stat
import subprocess  # nosec B404
import sys
import tempfile
import time
from contextlib import ExitStack, contextmanager
from pathlib import Path

ROOT = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "chief"
STATE = ROOT / "inbox.json"
EMPTY = dict(
    state="absent", pid=None, cursor=None, pending=None, delivery=None, failure=None
)


class Failure(Exception):
    def __init__(self, reason, code=2):
        super().__init__(reason)
        self.code = code


@contextmanager
def lock(name, nonblocking=False):
    with (ROOT / name).open("a") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | (fcntl.LOCK_NB if nonblocking else 0))
        except BlockingIOError:
            yield False
        else:
            yield True


def valid_id(value):
    return type(value) is int and 0 <= value < 2**63


def load():
    try:
        data = json.loads(STATE.read_bytes())
    except FileNotFoundError:
        return EMPTY.copy()
    pending = data["pending"]
    if not valid_id(data["cursor"]) or (
        pending is not None and (not valid_id(pending) or pending <= data["cursor"])
    ):
        raise Failure("invalid cursor state")
    data.setdefault("tracked", {"decision": {}, "reply": {}})
    data.setdefault("tracking_failed", {"decision": [], "reply": []})
    data.setdefault("events", [])
    data.setdefault("events_pending", None)
    data.setdefault("events_delivery", None)
    batch = data["events_pending"]
    if bool(data["events"]) != (batch is not None) or (
        batch is not None
        and (
            not valid_id(batch)
            or batch != data.get("events_ack", 0) + 1
            or data["events_delivery"] not in ("submitted", "uncertain")
        )
    ):
        raise Failure("invalid event batch")
    return data


def save(data):
    with tempfile.NamedTemporaryFile(dir=ROOT, delete=False) as tmp:
        tmp.write(json.dumps(data).encode())
        tmp.flush()
        os.fsync(tmp.fileno())
    os.replace(tmp.name, STATE)
    directory = os.open(ROOT, os.O_DIRECTORY)
    try:
        os.fsync(directory)
    finally:
        os.close(directory)


def identity(address, database):
    info = Path(database).stat()
    if not stat.S_ISREG(info.st_mode):
        raise Failure("invalid database")
    return dict(
        participant="chief", address=address, device=info.st_dev, inode=info.st_ino
    )


def verify_database(data):
    stream = data["stream"]
    if identity(stream["address"], data["database"]) != stream:
        raise Failure("database changed")


def status():
    with lock("inbox.state.lock"), lock("inbox.lock", True) as free:
        data = load()
        data.pop("database", None)
        data["locked"] = not free
        if free:
            data["pid"] = None
            if data["state"] not in ("absent", "failed"):
                data["state"] = "stopped"
        print(json.dumps(data))


def acknowledge(last):
    with lock("inbox.state.lock"):
        data = load()
        if not valid_id(last) or data["cursor"] is None:
            raise Failure("invalid acknowledgment")
        verify_database(data)
        if last == data["cursor"]:
            return
        if data["pending"] is None or last < data["pending"]:
            raise Failure("acknowledgment does not cover pending wake")
        data.update(cursor=last, pending=None, delivery=None)
        if data["state"] == "pending":
            data["state"] = "acknowledged"
            if data["events_delivery"] != "uncertain":
                data["failure"] = None
        save(data)


def decode(raw):
    try:
        result = json.loads(raw)
    except ValueError:
        raise Failure("invalid service response") from None
    if (
        not isinstance(result, dict)
        or result.get("error")
        or result.get("service_error")
    ):
        raise Failure("service rejected request")
    return result


def herdr(*args):
    # Fixed commands from the supervised service PATH. No shell or message text.
    try:
        response = subprocess.run(  # nosec B603, B607
            ["herdr", *args],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=10,
            check=True,
        )
    except subprocess.CalledProcessError as error:
        # A structured application rejection requires intervention.
        if error.stdout:
            decode(error.stdout)
        raise Failure("Herdr unavailable", 1) from None
    except subprocess.TimeoutExpired:
        raise Failure("Herdr unavailable", 1) from None
    result = decode(response.stdout)["result"]
    if result is None:
        raise Failure("missing Herdr result")
    return result


def ready(args, data):
    verify_database(data)
    agent = herdr("agent", "get", args.pane)["agent"]
    if (
        agent["agent"] != "codex"
        or agent["pane_id"] != args.pane
        or str(agent["terminal_id"]) != args.terminal
    ):
        raise Failure("Chief identity changed")
    process = herdr("pane", "process-info", "--pane", args.pane)["process_info"]
    if process["foreground_process_group_id"] != args.pgid:
        raise Failure("Chief foreground changed")
    return agent["agent_status"] in ("idle", "done")


def update_events(args):
    with lock("inbox.state.lock"):
        data = load()
        if data["cursor"] is None:
            raise Failure("initialize listener first")
        verify_database(data)
        tracked = data["tracked"]
        retired = data.setdefault("retired", {"decision": [], "reply": []})
        if args.command == "track":
            for number in args.ids:
                if not valid_id(number) or not number:
                    raise Failure("invalid tracking ID")
                failed = data["tracking_failed"][args.kind]
                if number in failed:
                    failed.remove(number)
                if number not in retired[args.kind]:
                    tracked[args.kind].setdefault(str(number), 0)
        else:
            if args.batch != data["events_pending"]:
                if args.batch == data.get("events_ack"):
                    return
                raise Failure("wrong events batch")
            for event in data["events"]:
                kind, number = event["kind"], event["id"]
                if event["outcome"] == "deferred":
                    tracked[kind][str(number)] = event["deferred_event"]
                else:
                    del tracked[kind][str(number)]
                    retired[kind].append(number)
            data.update(
                events=[],
                events_pending=None,
                events_delivery=None,
                events_ack=args.batch,
            )
        save(data)


def commands(data):
    address = data["stream"]["address"]
    if data["pending"] is None:
        yield ("inbox", data["cursor"]), [
            "wait-inbox",
            address,
            "chief",
            "--after",
            str(data["cursor"]),
            "--announce-presence",
        ]
    if data["events_pending"] is None:
        for kind, items in data["tracked"].items():
            for number, after in items.items():
                if int(number) in data["tracking_failed"][kind]:
                    continue
                command = (
                    ["wait-message", address, number]
                    if kind == "reply"
                    else ["wait", address, number, "--after-event", str(after)]
                )
                yield (kind, int(number)), command


def outcome(key, raw, data):
    kind, number = key
    event = decode(raw)
    item = event.get("id")
    if not valid_id(item):
        raise Failure("invalid event ID")
    if kind == "inbox":
        if item <= number or event.get("message") is None:
            raise Failure("invalid inbox event")
        return item
    if item != number:
        raise Failure("wrong tracked ID")
    meta = dict(kind=kind, id=number)
    if kind == "reply":
        if event.get("response") is not None:
            return dict(meta, outcome="response")
    elif event.get("answer") is not None:
        return dict(meta, outcome="answer")
    else:
        replacement = event.get("superseded_message_id")
        deferred = event.get("deferred_event")
        if valid_id(replacement) and replacement:
            return dict(meta, outcome="superseded", superseded_message_id=replacement)
        if valid_id(deferred) and deferred > data["tracked"][kind][str(number)]:
            return dict(meta, outcome="deferred", deferred_event=deferred)
    raise Failure("invalid tracked outcome")


def submit(args, data, results):
    # Freeze each batch before submission, even if delivery becomes uncertain.
    inbox = ("inbox", data["cursor"])
    if inbox in results:
        number = results.pop(inbox)
        data["pending"] = number
        field = "delivery"
        prompt = f"Chief inbox {number}"
    else:
        number = data.get("events_ack", 0) + 1
        data.update(events_pending=number, events=list(results.values()))
        results.clear()
        field = "events_delivery"
        prompt = f"Chief events {number}"
    data.update(state="pending", failure="verify delivery before acknowledgment")
    data[field] = "uncertain"
    save(data)
    try:
        herdr("agent", "prompt", args.pane, prompt)
    except (Failure, OSError, KeyError, TypeError):
        return
    data[field] = "submitted"
    if "uncertain" not in (data["delivery"], data["events_delivery"]):
        data["failure"] = None
    save(data)


def finish_wait(child, key, data):
    try:
        raw, _ = child.communicate(timeout=10)
    except subprocess.TimeoutExpired:
        child.kill()
        child.wait()
        raise Failure("Aviary output stalled", 1) from None
    if child.returncode:
        raise Failure("Aviary wait failed", 1)
    return outcome(key, raw, data)


def multiplex(args, selector, children):
    # Local timeouts notice registrations/acks and check target liveness.
    # Only native blocking waits contact Aviary, one per outstanding ID.
    results = {}
    check = 0.0
    previous_batch = None
    while True:
        with lock("inbox.state.lock"):
            data = load()
            # A later result may arrive while an earlier batch is awaiting ack.
            # Keep it separate. The native wait can replay it after a restart.
            sendable = bool(results) and (
                ("inbox", data["cursor"]) in results or data["events_pending"] is None
            )
            if sendable and previous_batch and not data["events_pending"]:
                check = 0.0
            previous_batch = data["events_pending"]
            if time.monotonic() >= check:
                available = ready(args, data)
                check = time.monotonic() + (3 if sendable else 60)
                if sendable and available:
                    submit(args, data, results)
                    check = time.monotonic() + (1 if results else 60)
                    continue
            state = (
                "busy"
                if sendable
                else "pending" if data["events"] or data["pending"] else "listening"
            )
            if state != data["state"]:
                data["state"] = state
                data["failure"] = (
                    "verify delivery before acknowledgment"
                    if "uncertain" in (data["delivery"], data["events_delivery"])
                    else None
                )
                save(data)
        for key, command in commands(data):
            if key in children or key in results:
                continue
            child = subprocess.Popen(  # nosec B603, B607
                ["aviary", *command],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
            )
            children[key] = child
            selector.register(child.stdout, selectors.EVENT_READ, key)
        timeout = min(0.5, max(0, check - time.monotonic()))
        for readable, _ in selector.select(timeout):
            key = readable.data
            child = children.pop(key)
            selector.unregister(readable.fileobj)
            try:
                results[key] = finish_wait(child, key, data)
            except Failure:
                kind, number = key
                if kind == "inbox":
                    raise
                # Park only this ID. Explicit registration is the retry signal.
                with lock("inbox.state.lock"):
                    latest = load()
                    latest["tracking_failed"][kind].append(number)
                    save(latest)
                continue
            check = min(check, time.monotonic() + 0.15)


def listen(args):
    if os.getenv("HERDR_ENV") != "1":
        raise Failure("Herdr managed context required")
    if args.pgid <= 0 or not valid_id(args.after):
        raise Failure("invalid listener configuration")
    stream = identity(args.address, args.database)
    with lock("inbox.state.lock"):
        data = load()
        if data["cursor"] is None:
            data.update(stream=stream, cursor=args.after)
        elif data["stream"] != stream or args.after > data["cursor"]:
            raise Failure("stream or cursor conflict")
        data.update(
            database=str(Path(args.database).absolute()),
            pid=os.getpid(),
            pane=args.pane,
            terminal=args.terminal,
            pgid=args.pgid,
        )
        save(data)
    children = {}
    with selectors.DefaultSelector() as selector:
        try:
            multiplex(args, selector, children)
        finally:
            for child in children.values():
                child.kill()
                child.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("status")
    commands.add_parser("ack").add_argument("last", type=int)
    track = commands.add_parser("track")
    track.add_argument("kind", choices=("decision", "reply"))
    track.add_argument("ids", type=int, nargs="+")
    commands.add_parser("ack-events").add_argument("batch", type=int)
    run = commands.add_parser("run")
    for name in ("address", "database", "pane", "terminal", "pgid", "after"):
        run.add_argument(
            "--" + name, required=True, type=int if name in ("pgid", "after") else str
        )
    args = parser.parse_args()
    os.umask(0o077)
    ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
    if ROOT.is_symlink() or ROOT.stat().st_uid != os.getuid():
        raise Failure("unsafe state directory")
    if args.command == "status":
        return status()
    if args.command == "ack":
        return acknowledge(args.last)
    if args.command in ("track", "ack-events"):
        return update_events(args)
    with ExitStack() as stack:
        # Serialize the nonblocking probe with status, which briefly takes the same lock.
        with lock("inbox.state.lock"):
            acquired = stack.enter_context(lock("inbox.lock", True))
        if not acquired:
            raise Failure("listener already running")
        try:
            listen(args)
        except (Failure, OSError, KeyError, TypeError, ValueError) as error:
            reason = (
                str(error)
                if isinstance(error, Failure)
                else "invalid state or unavailable dependency"
            )
            with lock("inbox.state.lock"):
                data = load()
                if data["cursor"] is not None:
                    data.update(state="failed", failure=reason)
                    save(data)
            raise


if __name__ == "__main__":
    try:
        main()
    except Failure as error:
        print(error, file=sys.stderr)
        sys.exit(error.code)
    except (OSError, KeyError, TypeError, ValueError):
        print("invalid state or unavailable dependency", file=sys.stderr)
        sys.exit(2)
