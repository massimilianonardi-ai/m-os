# Objectives and requirements

Status: approved direction; detailed acceptance proposal. See [architecture](architecture.md) and [tests](tests.md).

| ID | Requirement |
| --- | --- |
| REQ-01 | A centrally installed, versioned m-os JS library has one physical payload; selected versions are context-specific. |
| REQ-02 | pkg v2 publishes JS library directories with link/lib/js; no dummy executable or shell/Java artifact. Existing v1 and sh/java contracts remain unchanged. |
| REQ-03 | context manages JS_PATH and selected export roots, with deterministic activation/replacement and validated child re-entry. |
| REQ-04 | Node and external-app Electron use native node_modules, directory symlinks, both preserve-symlinks flags; no managed NODE_PATH, globalPaths mutation or custom loader. Both CommonJS and ESM work. |
| REQ-05 | mk prepares local outputs/dependencies after build, and the existing launcher prepares installed app views in state. One implementation of view creation. Same application imports and asset URLs in development/production. |
| REQ-06 | Browser uses explicit public artifacts and stable URLs, not NODE_PATH, native Node loaders or unsafe Electron renderer access. |
| REQ-07 | Trust pkg-catalog preparation for immutability; no payload copies, integrity scans, chmod/chown through links, or per-file synchronization. Do not silently substitute versions or hardlinks. |
| REQ-08 | npm dependencies remain separate, version-locked with their own graph; pursue a shared physical npm store without forcing npm packages into catalog or flattening incompatible transitive versions. |
| REQ-09 | Non-JS package launch and mk actions retain current behavior; do not globally override NODE_OPTIONS or existing user NODE_PATH. Fail clearly if managed view preparation is impossible. |

| Use case | Observable acceptance |
| --- | --- |
| UC-01 Local build | mk builds dependencies and selects explicitly mapped local artifacts without publishing; same imports resolve. |
| UC-02 Installed app | pkg integrates library-only JS package; launch through existing command, no source checkout or mk required. |
| UC-03 Native resolution | Node and Electron main execute CJS, ESM-only entry and transitive imports in two pinned views. |
| UC-04 Browser/Electron renderer | Host serves explicit public JS; classic scripts and native import-map examples resolve, sandbox retained. |
| UC-05 Isolation/lifecycle | Two contexts coexist without swapping links; local additions/removals visible; duplicate exports or missing targets fail; npm graph tested independently. |
| UC-06 Compatibility | Existing context, pkg, launcher, mk and JSC tests pass; no regression to PATH/CLASSPATH and normal actions. |

Exclusions: native-addon universal compatibility, packaged Electron executable changes and new npm manager implementation are not established by current probes. Supported platforms require actual link/runtime validation.
