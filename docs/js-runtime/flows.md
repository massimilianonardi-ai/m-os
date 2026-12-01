# Component and code design proposal

Source evidence: m-os d923420a7dc2d2642f2b85304a5f1128abedc4c8: lib/sys/sh/pkg/pkg-integration.lib.sh (_pkg_integration_libraries_validate/materialize, _pkg_integration_v2_validate_definition), pkg-common.lib.sh (_pkg_v2_root_target_validate), context.lib.sh (_context_libraries_validate, _context_envelope_build/validate, context), pkg-launch.lib.sh (launcher, _pkg_launch_dependencies_apply), bin/sys/state-path. m-mk 9475f8a1785772532becd4f877f243c26ab1a2a6: lib/mk.lib.js process spawnSync, context re-entry and fingerprints; docs/context-integration. m-textedit-web 3d7ddfd4ae5503e026a4d430caed60cf151de81b: docs/installed-library-boundary.md describes existing explicit asset roots (old file-export proposal superseded).

| Owner | Proposed change | Not responsible for |
| --- | --- | --- |
| pkg integration/common | extend typed export directory mode; validate/materialize opt-in descriptor with existing helpers | runtime selection, npm |
| context | JS export validation, prefix lifecycle, envelope compatibility and readonly preflight | creating app views or running JS |
| shared js runtime library | normalize explicit roots, map names, construct/reuse view, report failures | selection of pkg versions, launching runtimes, npm installs |
| launcher | opt-in descriptor lookup, state scope/instance, call builder, child env, existing target exec | duplicating view builder, changing generic command semantics |
| mk | validate new opt-in member; call shared bridge after existing build/dependency/context preparation; spawn existing process | duplicate resolver, installed runtime build |
| consumer host | browser URL mapping/import map, sandbox and public containment | package selection, serving private payloads |

## Runtime preparation

1. Obtain cache base: installed via state-path <existing launch scope> pkg <package> cache [instance]; development via state-path user sys mk cache. Append runtime/<key>. Key from canonical app root, selected logical name/target mapping and relevant format version (and graph identity if managed later). Include local paths so different projects do not alias. No payload checksum.
2. Enumerate validated JS roots; reject invalid names, duplicate installed exports, missing directory or ambiguous local mapping; explicitly override by logical name. Reject selected managed names shadowed by app/library-local node_modules entries (check only selected names); npm graph remains independent.
3. Build real view directories and app/library directory symlinks; optional public browser symlinks. Create temporary sibling, serialize publication per key and rename complete view; never replace targets in existing views. Reuse matching mapping; fail on inconsistent cache, no payload repair. Basic operational validation only.
4. Return view root; pass lexical app entry, do not realpath the projected launch entry. Append both native flags in relevant child only. Caller owns execution and errors; no fallback to physical entry on failure.
5. Local additions/removals below linked directories appear immediately (module cache in running process remains native behavior). Source build must finish before launch. New mappings receive new key. Initial cleanup explicit when no consumers active; no automatic deletion of live views or global cache sweeper.

## Errors and compatibility

Invalid descriptor fails integration before publication. Duplicate exports/invalid context fail without changing active context. Unavailable links/entry/permissions fail managed preparation without changing installed packages or mutating old view. Windows symlink creation failure is explicit; no privilege escalation or hardlink fallback. Normal launcher still performs its existing state compatibility check, HOME/env/provider initialization and target validation. Existing mk context re-entry, dependency ordering, operation goal mapping, incremental/watch fingerprints must include new opt-in config/effective graph only when opted in. NODE_OPTIONS flags may affect npm/native modules; verify exact runtime/graph. The generic Electron executable with external JS app is the verified model, not an arbitrary packaged Electron binary.
