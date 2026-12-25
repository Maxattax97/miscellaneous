---
name: systems-engineering
description: Turns stakeholder feedback or a backlog into a traceable systems engineering baseline and delivery plan. Use to consolidate user stories, derive requirements and acceptance criteria, align operations and architecture, or sequence and deliver linked implementation and verification tickets.
---

# Systems engineering

Carry stakeholder intent through stories, requirements, design, verification, and delivery. Use the repository's existing documents and conventions. For planning alone, deliver and check the requested artifacts, then stop. When implementation is authorized, update only the planning needed to resolve gaps affecting delivery and proceed to ready work within scope.

## Capture and reconcile intent

- Compare scratch notes with stories, decisions, implementation, and actual evidence. Give each item a disposition. Fold unmet needs into existing or new stories, recognize implemented behavior and its verification limits, and keep defects, investigations, and unresolved product or design questions visible. Prune source notes only within the user's authorization and after confirming their intent is preserved.
- Write stories around the actor, need, and outcome. Consolidate duplicates into their strongest existing IDs, preserve distinct actors or outcomes, and maintain an old-to-current mapping where prior requirements or tests cite merged or retired IDs. Preserve release scope and mark proposals or delegated choices explicitly.
- Resolve routine choices the user delegated and record the rationale. Where an ambiguity would change product scope or an acceptance obligation, isolate the decision and proceed with independent work.

## Derive and review the baseline

- Give each requirement a stable ID, source, release, observable obligation, and verification method with a clear pass condition. Split compound stories where their obligations can fail independently. Reuse a requirement when it already covers the need. Trace every in-scope story in both directions or give it a disposition, such as deferred discovery or out of scope.
- Define the actor, trigger, normal flow, interruption or failure, and recovery in the concept of operations. Allocate system responsibilities in architecture, including who owns state and which interfaces cross boundaries. Record selected designs, rejected options when useful, and unresolved parameters with their owners, evidence needs, and affected work.
- Reconcile revisions with the current baseline. Preserve requirement and test IDs where their meaning survives. If a criterion changes, say which evidence still applies and what must be rerun. Keep stakeholder approval, implementation, verification, and operational acceptance visible as distinct states.

### Publish a requested full baseline

- When the user asks for a full baseline, link the authoritative stories, requirements, verification plan, ordered implementation and verification tickets, and traceability from the README or project index. Follow any reference layout the user explicitly names. Use a compact equivalent only when it still exposes every requested artifact. Keep scratch notes and proposals separate from the formal baseline, and preserve them unless the user authorizes pruning.
- Before handoff, follow the README or index links and check that they resolve to the current artifacts. Verify forward traceability from stories through requirements to verification and tickets, and reverse traceability from checks and tickets back to the requirements and source stories. Check acceptance evidence against its criteria and keep planned or missing evidence explicit. Verify that direct ticket prerequisites are valid and that the dependency graph has no cycles.

## Plan and execute delivery

- Prefer the smallest end-to-end slice that delivers the highest-impact outcome. Assign release and user-impact priority independently. Make implementation and verification tickets small enough to complete and accept independently. Cite requirement and test IDs, state the prerequisites, and split broad delivery groups where they conceal separate deliverables.
- Work from the highest-priority ready item in the active release. Give necessary prerequisites its effective priority. Use direct ticket dependencies and check for cycles. Generate any requested dependency diagram from the same relationships, with arrows from prerequisites to dependents. See [planning and evidence examples](references/planning-and-evidence.md) when designing checks or a delivery graph.
- Under implementation authorization, verify through normal entry points. Record the commit, relevant setup, test, result, and limitations. Reuse evidence when the criterion, affected behavior, environment and required freshness still match. Run checks for changed or uncovered risks and any mandated suite. Use representative operators and environments to validate workflow outcomes. Keep tests planned, locally exercised, or accepted according to the evidence actually obtained.
- Distinguish prerequisites for implementation from gates for acceptance or release. Block only the work that depends on a missing condition. When reviewing delivery behavior, use the [regression cases](references/planning-and-evidence.md#delivery-regression-cases).
- For an autonomous run, define completion against the scoped backlog and release gates. Record exact blockers, progress independent work, and retain planned checks when people, equipment, or access are unavailable. Make incremental commits and push only as authorized by the user and repository policy.
