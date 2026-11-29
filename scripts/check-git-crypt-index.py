#!/usr/bin/env python3
"""Reject plaintext staged for paths protected by git-crypt attributes."""

from __future__ import annotations

import subprocess
import sys


def git(*args: str, input: bytes | None = None) -> bytes:
    return subprocess.check_output(["git", *args], input=input)


paths = [path for path in git("ls-files", "-z").split(b"\0") if path]
if not paths:
    raise SystemExit(0)

attribute_output = git(
    "check-attr", "-z", "filter", "--stdin", input=b"\0".join(paths) + b"\0"
)
fields = attribute_output.split(b"\0")
protected = [
    fields[index]
    for index in range(0, len(fields) - 2, 3)
    if fields[index + 2] == b"git-crypt"
]

plaintext = []
for path in protected:
    staged = git("show", ":" + path.decode("utf-8", errors="surrogateescape"))
    if not staged.startswith(b"\0GITCRYPT"):
        plaintext.append(path.decode("utf-8", errors="replace"))

if plaintext:
    print("Refusing to commit unencrypted git-crypt paths:", file=sys.stderr)
    for name in plaintext:
        print(f"  {name}", file=sys.stderr)
    raise SystemExit(1)
