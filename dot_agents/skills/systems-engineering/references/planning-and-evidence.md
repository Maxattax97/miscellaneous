# Planning and evidence examples

## Trace an outcome across the documents

A scratch note says, “After an interruption, a recipient misses requests.” One plausible story is “As a recipient, I want accepted requests to remain discoverable after reconnecting so I can resume work.” Ask what state the system owns, what “accepted” means, and where the user resumes.

- **Concept of operations.** A recipient starts a wait, disconnects, and reconnects. A sender submits during the interruption. The recipient resumes and finds the new request. A sender whose acknowledgment was lost can determine the outcome using the original submission identity.
- **Requirements.** SYS-021 requires retrieval of accepted requests addressed to the recipient after reconnect. SYS-022 requires equivalent retries to return the original acceptance outcome without creating another request. Both trace to the story if both behaviors are in scope. State the supported failure boundary and keep externally observed effects out of a guarantee about internal record deduplication.
- **Verification.** For T-021, interrupt a recipient before a known submission, reconnect it, and verify the accepted item is retrievable and unrelated items remain excluded. For T-022, suppress acknowledgment after commit, retry the same identity, and verify one stored request with the original outcome. Use a disposable test store. Distinguish service-process interruption from a machine crash or storage failure.
- **Validation.** Observe a representative recipient recover actual work. Record whether they can identify what needs action and continue without reconstructing state. This measures workflow usefulness alongside the technical pass conditions.
- **Tickets.** Separate the delivery mechanism from resume and the end-to-end demonstration when each has distinct work or prerequisites. Give the verification slice a deliverable and evidence requirement. Keep signal delivery, durable state, and user-visible handling distinct when those states can diverge.

When a performance or capacity bound is open, record the metric, workload and environment, who agrees the bound, and the dependent test. A measurement can characterize current behavior while acceptance remains open.

## Keep traceability and scheduling consistent

Use the existing format or the smallest usable equivalent.

| Record | Useful fields |
|---|---|
| Story | ID, actor, need, outcome, release, disposition when removed or deferred |
| Requirement | ID, source IDs, release, obligation, acceptance criterion, verification ID |
| Ticket | ID, release, priority, direct prerequisites, deliverable, requirement and test IDs, state |
| Evidence | Test or validation ID, commit, setup, expected and observed results, result, limitations or artifact |
| Decision | Question, status, chosen option and rationale or evidence needed, owner, affected IDs |

A release is a scope boundary. Priority orders ready work within that boundary. Evaluate impact by frequency, consequence, confidence in safe recovery, and whether the work unblocks a valuable flow. Treat a delivery group as complete when its required children are complete. Preserve the distinction between blocking dependencies, useful coordination, and prerequisites outside the backlog.

For a linked backlog and Mermaid diagram, check that the ticket IDs are unique, every dependency names an existing ticket, and the graph is acyclic. Compare the declared diagram nodes and edges against the backlog, including isolated tickets. Keep the underlying relationships in one source and derive other views from them. For requirements, check both trace directions, story coverage or dispositions, matching test IDs and existence of ticket references. These structural checks complement execution evidence.
