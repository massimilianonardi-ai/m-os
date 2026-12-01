# Architecture and decisions

Status: main direction approved, remaining contracts proposed for consolidated approval. [Requirements](requirements.md) · [Interfaces](interfaces.md).

```text
pkg-catalog -> pkg -> versioned payload + link/lib/js
                             |
                         context -> JS_PATH
                             |
     mk (local overrides) -> shared view builder <- launcher (installed)
                             |
                   state/cache/runtime/<key>/
                     app -> physical app directory
                     node_modules/<name> -> selected export directory
                     web/js/<name> -> declared public browser directory
                             |
                Node/Electron main + web/protocol host
```

| Decision | Status / rationale |
| --- | --- |
| ADR-01 Central immutable m-os payload, directory exports and context pinning | Approved. |
| ADR-02 Per-context native node_modules view, symlink app and libraries, preserve-symlinks + preserve-symlinks-main | Approved. Observed with Node 22.16.0 and Electron 45.5.0 (embedded Node 24.22.3); two pins, CJS and ESM import. |
| ADR-03 No managed NODE_PATH, private loader or hardlink file projection | Approved. Node 26.13.1 NODE_PATH CJS worked; Electron ignored all paths including node_modules suffix. globalPaths.push failed on both. |
| ADR-04 pkg-catalog owns immutability, runtime trusts prepared payloads | Approved; no runtime integrity enforcement. |
| ADR-05 Reusable cache keyed by app identity/physical root and effective mapping, built atomically; never retarget an existing view | Proposed concrete lifecycle. A digest identifies mapping metadata only, not package content or integrity. |
| ADR-06 Explicit opt-in per installed command / mk process action | Proposed; no runtime heuristics or global environment change. Existing launch executable remains target. |
| ADR-07 Browser public subtree convention and URL adapter at consumer host | Proposed. No web server inside pkg/context. |
| ADR-08 npm graph retained separately; evaluate an existing shared-store manager after core vertical slice | Approved separation/shared-store objective; exact manager/graph compatibility unverified. No new manager, no assumption pnpm works with preservation flags. |

A selected m-os logical name maps to exactly one physical directory per view. Different views may map the same name differently; concurrent apps do not alter one another's mapping. JS syntax is independent of package manager. Native dependencies and module identity may be affected by symlink preservation, so test actual graph rather than promise all packages work.

No implicit install, application-wide loader patch, new user-facing launch workflow, or runtime repair of catalog payload. Explicit operational checks are not payload integrity scans.
