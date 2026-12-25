"""Check authorized tmux panes locally. Emit only pane IDs and change signals."""

import argparse
import re
import subprocess
import time

PROMPT = re.compile(
    rb"\b(?:password|passphrase|verification code|one.time (?:password|code)|"
    rb"authenticat(?:ion|or) code|mfa|otp|pin|touch your security key)\b"
    rb"[^\r\n]{0,160}[:?!.]\s*$",
    re.IGNORECASE,
)


def read_tmux(deadline, *args):
    return subprocess.run(
        ["tmux", *args],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        stdin=subprocess.DEVNULL,
        check=True,
        timeout=min(5, max(0.01, deadline - time.monotonic())),
    ).stdout


def watch(panes, seconds):
    deadline = time.monotonic() + seconds
    foreground = {}
    while time.monotonic() < deadline:
        start = time.monotonic()
        for pane in panes:
            try:
                info = (
                    read_tmux(
                        deadline,
                        "display-message",
                        "-p",
                        "-t",
                        pane,
                        "#{pane_id} #{pane_dead} #{pane_current_command}",
                    )
                    .strip()
                    .split(maxsplit=2)
                )
                if len(info) != 3 or info[:2] != [pane.encode(), b"0"]:
                    print(pane, "unavailable")
                    return 1
                visible = read_tmux(deadline, "capture-pane", "-p", "-t", pane)
            except (OSError, subprocess.SubprocessError):
                print(pane, "unavailable")
                return 1
            if PROMPT.search(visible.rstrip()[-512:]):
                print(pane, "prompt-candidate")
                return 0
            if foreground.setdefault(pane, info[2]) != info[2]:
                print(pane, "foreground-changed")
                return 0
        time.sleep(max(0, min(start + 30, deadline) - time.monotonic()))
    print("checkpoint")
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seconds", type=int, required=True)
    parser.add_argument("panes", nargs="+")
    args = parser.parse_args()
    if args.seconds <= 0 or any(not re.fullmatch(r"%[0-9]+", p) for p in args.panes):
        parser.error("expected positive seconds and tmux pane IDs such as %3")
    raise SystemExit(watch(list(dict.fromkeys(args.panes)), args.seconds))
