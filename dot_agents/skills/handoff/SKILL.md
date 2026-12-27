---
name: handoff
description: Prepares a handoff for a successor or a context reset, preserving scope, progress, and recovery instructions.
---

# Handoff

Treat any supplied focus as the next session's priority. Tailor the level of detail while retaining every outstanding request and constraint.

## Choose the destination

- Honor the requested format and location. For chat-only delivery, reply inline without writing a file.
- Otherwise reuse the established record and format for this work, including durable role handoffs. Update the same record before a reset.
- For a new ad hoc handoff, choose an OS temporary directory (`$TMPDIR` or `/tmp`, Windows `%TEMP%`). Verify it resolves outside the workspace, then securely create a unique, owner-only Markdown file there.
- For file delivery, verify the save and return the literal absolute path in plain text.

## Write for a fresh agent

Start with the date, time and timezone and a reminder to recheck changing state before acting. Fit this into the opening section of an established format. Lead with the objective and current status.

Keep the brief usable on its own. Point to specs, plans, decisions, issues, commits and diffs by path or URL instead of copying them. Omit private transcripts, credentials, sensitive personal details and secrets, including those in commands and links.

- **Authority.** Preserve the latest corrections, authorized scope, prohibitions, pause or stop instructions, expiry, resumption conditions and who can authorize resumption.
- **Progress.** Identify completed work, affected paths, decisions and validation results. Distinguish confirmed outcomes from attempts and mark unknowns explicitly.
- **Outstanding work.** For each request give the owner if known, blockers, risks, assumptions, open decisions, next authorized step, relevant commands and acceptance criteria.
- **Interrupted work.** Record active jobs, pending side effects, the last confirmed checkpoint, where to check live status or receipts, and outstanding cleanup.
- **Worktrees.** List worktrees and branches you created, local changes and unpushed commits.
- **Suggested skills.** Include a section naming relevant skills and when to load each. Use an existing section if the format is fixed.

## Recover safely

Check current instructions, stops and expiry first. A handoff grants no permission to restart or clean up. Reconcile ownership and live state before acting. Verify uncertain outcomes before repeating an action. Preserve worktrees unless removal is authorized and you have verified no local work or unpushed commits would be lost.
