# Verification and acceptance plan

Status: probes observed; product checks pending. [Requirements](requirements.md) · [Execution plan](execution-plan.md).

| ID | Scope / assertion | Status |
| --- | --- | --- |
| PROBE-01 | Node 22.16.0 physical app and libraries, two symlink views, both flags, CJS and ESM transitive pins | Observed isolated |
| PROBE-02 | Node 26.13.1 NODE_PATH direct/flat, CJS pinning; Electron 45.5.0 ignored NODE_PATH; bare ESM fails both | Observed target |
| PROBE-03 | Electron 45.5.0 external app symlink, CJS main + native dynamic import, two views, both flags; a -> b-v1/v2 | Observed target |
| PROBE-04 | globalPaths.push true, resolve.paths false, require fails in both target runtimes | Observed target |
| TEST-01 / UC-02,06 | Integrate v2 JS-only directory export; reject escape, missing/file target, invalid names; existing sh/java and v1 tests | Pending |
| TEST-02 / UC-03,05,06 | context activation/replacement, JS_PATH host unset/empty/suffix, duplicate rollback, legacy envelope v1/v2 and new child re-entry, multi-package ordering | Pending |
| TEST-03 / UC-03,05 | shared view: two pins in parallel, local additions/removals, stale target, shadow collision, space-containing paths, concurrent cache publish, no file copies | Pending |
| TEST-04 / UC-02,03 | real installed opted-in Node and Electron commands, correct logical entry, ESM-only main, effective NODE_OPTIONS, args, state scope and unchanged non-JS launch | Pending |
| TEST-05 / UC-01,06 | mk build then local override vs installed library, process actions, tests via mk goals, existing JSC and context/watch behavior | Pending |
| TEST-06 / UC-04 | host mounts only public subtree, traversal/outside symlink rejection, classic browser script, import map ESM, Electron renderer sandbox | Pending |
| TEST-07 / UC-05 | npm shared-store candidate with lockfile, two incompatible transitive versions, CJS/ESM and native addon/module identity where required; preserve flags | Pending |
| TEST-08 / UC-01–06 | TextEdit clean install vs source, web and Electron, no sources required in installed runtime; real runtime acceptance | Pending |

Prerequisite m-os envelope order defect fixed at d923420a7dc2d2642f2b85304a5f1128abedc4c8; user's node/electron version launches confirmed, full regression suite not evidenced. Use existing m-os CI and mk goals where applicable; isolated shell probes do not count as installed acceptance. Do not require another exploratory probe of already observed basic resolution. Linux target tested; macOS/Windows not established.
