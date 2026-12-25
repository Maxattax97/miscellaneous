# Interactive prompt detection

Ask the assigned agent to report authentication from a separate control context immediately. A subprocess can wait for input under a working agent. Confirm the original target and operator access before inspecting any visible pane. Never parse private transcripts or put screen contents into messages, logs or handoffs.

For authorized external tmux panes without equivalent prompt coverage, run the bundled helper from the installed Chief directory with Python 3 and tmux. Supply verified pane IDs on the current server and a bound in seconds ending at the next checkpoint. This example covers two panes for five minutes.

```sh
python3 scripts/watch-prompts.py --seconds 300 %1 %2
```

Filter helper output locally within the existing wait alongside agent and decision signals. Keep one owner and cancel or reuse it on other wakes. It reads the visible screen locally every 30 seconds, retaining no history on disk. It emits a pane ID and a signal, or `checkpoint` at expiry.

- `prompt-candidate` indicates a possible authentication prompt at the visible tail. Confirm with foreground state or an agent report. A stale match can repeat, so exclude it from the next wait until the state changes. Track a confirmed prompt through its decision and verify clearance after the operator acts.
- `foreground-changed` requires a fresh status check. A command may have exited.
- `unavailable` or a failed invocation means coverage is lost. Apply the [shared lost coverage rule](monitoring.md#events-and-lost-coverage). Report denied access promptly without repeating denied requests.
- `checkpoint` only indicates elapsed time. Consume it locally without prompting a model. Unrecognized prompts, including localized text, may be missed.

For a Herdr pane or an uncovered interactive step, use an authorized local change detector or deterministic local sampling every 30–60 seconds within the authorized bound while the step is at risk. Limit inspection to the relevant target. Use `herdr agent get` for metadata and, only when safe, a short visible read such as `herdr pane read "$pane" --source visible --lines 12`. Keep sensitive output local. An unmatched prompt or failed read never establishes progress.
