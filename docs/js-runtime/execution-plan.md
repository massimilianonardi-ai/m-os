# Execution plan proposal

Status: core resolution feasibility proven, detailed architecture review next. [Tests](tests.md).

| Step | Work / deliverable | Done condition |
| --- | --- | --- |
| STEP-01 | Native resolution and source investigation | Observed probes and inspected sources; complete for core direction |
| STEP-02 | Consolidate package/context/view/launch/mk/browser contracts | Review proposed public interfaces and boundaries; approve material choices before product code |
| STEP-03A | Minimal end-to-end installed Node slice: pkg v2 JS export, context JS_PATH, shared view, opted-in launcher | TEST-01–04 relevant Node path; product manuals with code |
| STEP-03B | Extend same installed view to Electron and mk local build/test | TEST-04–05, no separate resolver |
| STEP-03C | Browser projection and consumer host contract | TEST-06; explicit public assets only |
| STEP-03D | Third-party shared-store graph integration | TEST-07; select existing manager only on evidence, no forced flattening |
| STEP-04 | Clean TextEdit web/Electron acceptance and regression review | TEST-08 and relevant CI; verified docs, release/install compatibility, handoff |

Sequence: 03A → 03B → 03C → 03D → 04; avoid unrelated product rewrites. First milestone uses tiny fixtures, not a full TextEdit migration. At each step inspect current source, make minimal edits, test, review code/ownership, update affected manuals/docs. Work autonomously after contract approval and authorized code scope, stop only for real architectural conflict/access blocker; no repeated technical microapprovals.

Risk gates: package compatibility, view path/flag behavior, browser public boundary, npm graph/native addons, target platform link support. If an npm graph requires a different architecture, bring that specific tradeoff to operator; do not silently install duplicates or replace the tested native loader.
