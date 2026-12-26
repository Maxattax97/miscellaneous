"""Offline CLI regression tests. Child PATH contains only the two test doubles."""

import json
import os
import signal
import subprocess  # nosec B404
import sys
import tempfile
import time
import unittest
from pathlib import Path

HELPER = (
    Path(__file__).resolve().parents[1] / "dot_agents/skills/chief/scripts/inbox.py"
)

FAKE = r"""
import json, sys, time
from pathlib import Path
args = sys.argv[1:]
if Path(sys.argv[0]).name == "aviary":
    if args[0] in ("wait", "wait-message"):
        item = int(args[2])
        after = int(args[args.index("--after-event")+1]) if "--after-event" in args else 0
        with open("subscriptions","a") as out:
            print(args[0], item, after, file=out)
        path = Path(f"{args[0]}-{item}-{after}")
        while not path.exists():
            time.sleep(.05)
        print(path.read_text())
        sys.exit()
    if args[0] != "wait-inbox" or "--announce-presence" not in args:
        sys.exit(1)
    after = int(args[args.index("--after")+1])
    with open("waits","a") as out:
        print(after, file=out)
    while True:
        for item in Path("inbox").read_text().split():
            if int(item) > after:
                print(json.dumps({"id":int(item), "message":{"body":"PRIVATE_FIXTURE"}}))
                sys.exit()
        time.sleep(.05)
elif args[:2] == ["agent","get"]:
    agent = dict(agent="codex", pane_id="w8:p1", terminal_id="term_test",
                 agent_status=Path("status").read_text())
    print(json.dumps({"result":{"agent":agent}}))
elif args[:2] == ["pane","process-info"]:
    info = dict(pane_id="w8:p1",foreground_process_group_id=123)
    print(json.dumps({"result":{"process_info":info}}))
elif args[:2] == ["agent","prompt"]:
    if len(args)==4 and args[3].startswith("Chief events "):
        with open("batches","a") as out:
            print(int(args[3].removeprefix("Chief events ")), file=out)
        if Path("fail").exists():
            sys.exit(1)
        print(json.dumps({"result":{"ok":True}}))
        sys.exit()
    expected = "15" if Path("calls").exists() else "11"
    with open("calls","a") as out:
        print(args[2], "clean" if args[3:] == ["Chief inbox " + expected] else "invalid",file=out)
    if Path("fail").exists():
        sys.exit(1)
    print(json.dumps({"result":{"ok":True}}))
else:
    sys.exit(1)
"""


class BridgeTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.env = dict(
            PATH=folder.name,
            HOME=folder.name,
            XDG_STATE_HOME=folder.name,
            HERDR_ENV="1",
            HERDR_SOCKET_PATH=str(self.root / "socket"),
        )
        for name in ("herdr", "aviary"):
            path = self.root / name
            path.write_text(f"#!{sys.executable}\n" + FAKE)
            path.chmod(0o700)
        (self.root / "db").touch()
        (self.root / "status").write_text("idle")
        (self.root / "inbox").write_text("11 13")
        self.args = [
            "run",
            "--address",
            "127.0.0.1:7432",
            "--database",
            str(self.root / "db"),
            "--pane",
            "w8:p1",
            "--terminal",
            "term_test",
            "--pgid",
            "123",
            "--after",
            "10",
        ]

    def cli(self, *args):
        return subprocess.run(  # nosec B603
            [sys.executable, str(HELPER), *args],
            env=self.env,
            cwd=self.root,
            capture_output=True,
            timeout=6,
            text=True,
            check=False,
        )

    def start(self):
        log = self.root / "log"
        with log.open("ab") as out:
            proc = subprocess.Popen(  # nosec B603
                [sys.executable, str(HELPER), *self.args],
                env=self.env,
                cwd=self.root,
                stdout=out,
                stderr=out,
                start_new_session=True,
            )
        self.addCleanup(self.stop, proc)
        return proc

    def stop(self, proc):
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        proc.wait(timeout=5)
        self.assertNotIn("PRIVATE_FIXTURE", (self.root / "log").read_text())

    def lines(self, name):
        path = self.root / name
        return path.read_text().splitlines() if path.exists() else []

    def until(self, name, count):
        for _ in range(160):
            if len(self.lines(name)) >= count:
                return
            time.sleep(0.05)
        self.fail(f"Missing {name}: {self.lines('log')}")

    def test_batch_busy_duplicate_and_next_wake(self):
        (self.root / "status").write_text("working")
        self.start()
        self.until("waits", 1)
        self.assertEqual(self.cli(*self.args).returncode, 2)
        self.assertEqual(self.lines("calls"), [])
        (self.root / "status").write_text("idle")
        self.until("calls", 1)
        self.assertNotEqual(self.cli("ack", "9").returncode, 0)
        self.assertEqual(self.cli("ack", "13").returncode, 0)
        self.until("waits", 2)
        self.assertEqual(self.lines("waits"), ["10", "13"])
        self.assertEqual(self.lines("calls"), ["w8:p1 clean"])
        (self.root / "inbox").write_text("11 13 15")
        self.until("calls", 2)
        self.assertEqual(self.lines("calls"), ["w8:p1 clean"] * 2)

    def test_uncertain_delivery_survives_restart(self):
        (self.root / "fail").touch()
        proc = self.start()
        self.until("calls", 1)
        self.stop(proc)
        self.start()
        time.sleep(0.5)
        self.assertEqual(json.loads(self.cli("status").stdout)["pending"], 11)
        self.assertEqual(self.cli("ack", "13").returncode, 0)
        self.until("waits", 2)
        self.assertEqual(self.lines("calls"), ["w8:p1 clean"])

    def test_replaced_chief(self):
        self.args[self.args.index("--pgid") + 1] = "124"
        self.assertEqual(self.cli(*self.args).returncode, 2)
        self.assertEqual(self.lines("calls"), [])

    def test_decision_deferral_then_answer_and_reply(self):
        (self.root / "inbox").write_text("")
        self.start()
        self.until("waits", 1)
        for _ in range(2):
            self.assertEqual(self.cli("track", "decision", "41").returncode, 0)
        self.until("subscriptions", 1)
        self.assertEqual(self.lines("batches"), [])
        for index, (item, payload) in enumerate(
            [
                ("wait-41-0", {"id": 41, "answer": None, "deferred_event": 8}),
                ("wait-41-8", {"id": 41, "answer": {"text": "PRIVATE_FIXTURE"}}),
                (
                    "wait-message-52-0",
                    {
                        "id": 52,
                        "response": {"id": 66, "message": {"body": "PRIVATE_FIXTURE"}},
                    },
                ),
                ("wait-75-0", {"id": 75, "superseded_message_id": 76}),
            ],
            1,
        ):
            if index == 3:
                self.assertEqual(self.cli("track", "reply", "52").returncode, 0)
            if index == 4:
                self.assertEqual(self.cli("track", "decision", "75").returncode, 0)
            (self.root / item).write_text(json.dumps(payload))
            self.until("batches", index)
            batch = self.lines("batches")[-1]
            state = self.cli("status").stdout
            self.assertNotIn("PRIVATE_FIXTURE", state)
            self.assertEqual(json.loads(state)["events_pending"], int(batch))
            self.assertEqual(json.loads(state)["cursor"], 10)
            self.assertNotEqual(
                self.cli("ack-events", str(int(batch) + 1)).returncode, 0
            )
            self.assertEqual(self.cli("ack-events", batch).returncode, 0)
        self.assertEqual(len(set(self.lines("batches"))), 4)
        self.assertEqual(self.lines("calls"), [])
        self.assertEqual(self.lines("subscriptions").count("wait 41 0"), 1)

    def test_pending_decision_does_not_block_cancellation_inbox(self):
        (self.root / "inbox").write_text("")
        self.start()
        self.until("waits", 1)
        (self.root / "wait-21-0").write_text(
            json.dumps({"id": 21, "answer": {"text": "yes"}})
        )
        self.assertEqual(self.cli("track", "decision", "21").returncode, 0)
        self.until("batches", 1)
        (self.root / "inbox").write_text("11")
        self.until("calls", 1)
        self.assertEqual(self.cli("ack", "11").returncode, 0)
        state = json.loads(self.cli("status").stdout)
        self.assertEqual(state["cursor"], 11)
        self.assertEqual(state["events_pending"], int(self.lines("batches")[0]))

    def test_stop_while_waiting_and_database_change(self):
        (self.root / "inbox").write_text("")
        proc = self.start()
        self.until("waits", 1)
        self.stop(proc)
        info = json.loads(self.cli("status").stdout)
        self.assertFalse(info["locked"])
        self.assertEqual(info["cursor"], 10)
        (self.root / "db").rename(self.root / "old-db")
        (self.root / "db").touch()
        self.assertEqual(self.cli(*self.args).returncode, 2)
        self.assertEqual(self.lines("waits"), ["10"])
        self.assertEqual(self.lines("calls"), [])

    def test_failed_registration_isolated_and_uncertain_event_not_repeated(self):
        (self.root / "inbox").write_text("")
        proc = self.start()
        self.until("waits", 1)
        result = self.root / "wait-21-0"
        result.write_text('{"id":22,"answer":{}}')
        self.assertEqual(self.cli("track", "decision", "21").returncode, 0)
        self.until("subscriptions", 1)
        (self.root / "inbox").write_text("11")
        self.until("calls", 1)
        self.assertEqual(
            json.loads(self.cli("status").stdout)["tracking_failed"]["decision"], [21]
        )
        self.assertEqual(self.lines("batches"), [])
        self.assertEqual(self.cli("ack", "11").returncode, 0)
        (self.root / "fail").touch()
        result.write_text('{"id":21,"answer":{"text":"PRIVATE_FIXTURE"}}')
        self.assertEqual(self.cli("track", "decision", "21").returncode, 0)
        self.until("batches", 1)
        state = json.loads(self.cli("status").stdout)
        self.assertEqual(state["events_delivery"], "uncertain")
        self.assertEqual(state["tracking_failed"]["decision"], [])
        self.stop(proc)
        self.start()
        self.until("waits", 3)
        self.assertEqual(
            json.loads(self.cli("status").stdout)["events_pending"],
            state["events_pending"],
        )
        self.assertEqual(len(self.lines("subscriptions")), 2)
        self.assertEqual(len(self.lines("batches")), 1)


if __name__ == "__main__":
    unittest.main()
