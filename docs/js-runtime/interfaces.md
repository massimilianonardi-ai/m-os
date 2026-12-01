# Proposed interfaces

Status: proposal; do not treat examples as implemented. [Architecture](architecture.md) · [Flows](flows.md).

## IF-01 pkg v2 directory export

```text
range/link/lib/js/m-js-textedit  (regular text descriptor)
    ../../../root/lib/js/m-js-textedit
installed: <concrete>/link/lib/js/m-js-textedit -> ../../../root/lib/js/m-js-textedit
```

Reuse existing descriptor grammar, pkg_name_valid and root containment. JS only in v2; target must be an accessible directory inside root, not an arbitrary external path; existing sh/java regular-file validation unchanged. Names follow current m-os package-name grammar (npm scoped names are outside this first catalog export contract). Node-compatible export contains ordinary package.json/entrypoints as required by its consumer; pkg does not interpret JS or mandate a Node entry for browser-only exports. No extra export of private directories.

## IF-02 context

JS_PATH is an ordered, platform-delimited list of absolute library-export roots, one per selected concrete with JS exports. On activation prepend managed roots and preserve unrelated existing host entries (unset/empty and reactivation behavior analogous to CLASSPATH); publish m_CONTEXT_JS_PATH_PREFIX and host-set state. View builder consumes the **validated managed prefix**, not arbitrary host additions; mk can explicitly override with local exports. This avoids undeclared installed dependencies. Duplicate logical export names from different selected concretes fail, as with sh/java. New envelope version carries only necessary JS host-state bookkeeping and reconstructs prefix from validated selected concretes; retain v1/v2 readers and correct package order. Do not set NODE_PATH from context.

## IF-03 installed app opt-in

Proposed optional v2 range/js-app/<command> regular text file containing app directory relative to useful root (e.g. app). Require matching existing wrapper/target command and validated root-contained directory. Integrate data-only descriptor into concrete. Existing launcher executes the already validated executable target, but after context/provider/env setup and before exec, prepare view and provide m_JS_APP_DIR (logical app symlink), m_JS_WEB_DIR (public JS view root). Explicit wrapper uses logical entry:

```sh
exec node "$m_JS_APP_DIR/main.cjs" "$@"
# or:
exec electron "$m_JS_APP_DIR" "$@"
```

Existing facility dependencies select runtime executable; no new runtime selector system. For opted-in launch append required preserve flags to effective NODE_OPTIONS, preserve unrelated options, unset NODE_PATH only in that launch environment. Protect generated paths from subsequent env override. No change for non-opted-in commands.

## IF-04 mk v2 process action

Proposed opt-in member of existing process action; command and user args retained:
```json
{"type":"process","command":"node","args":["--port","8080"],
 "jsRuntime":{"app":"dist/app","entry":"main.cjs",
 "libraries":{"m-js-textedit":"../library/dist/lib"}}}
```

Paths relative to project directory; entry relative to app, Electron may use "." for app directory; reject escape/missing entry. Explicit local logical names map to built export directories; override matching selected name only, duplicate local names error. Prepare after dependencies/build and within effective selected context, then invoke existing process action with logical entry prepended to args and child-scoped env; preserve cwd, exit status, args, watch and non-opted-in actions. Runtime executable flags, if needed, require an explicit design rather than guessing argv; first slice supports application args only with runtime opts in NODE_OPTIONS.

## IF-05 shared view

One POSIX shell implementation in m-os with a narrow internal process bridge for mk (proposed bin/sys/js-runtime-view); launcher calls the same library. Input: resolved cache base via state-path, absolute app root, validated context roots and optional explicitly mapped local overrides; output: one absolute logical view root (stdout), failure nonzero and diagnostic stderr. No implicit package install or execution. Paths passed as argv, not evaluated shell fragments. No public new user launch workflow.

## IF-06 browser

Optional public directory convention: <export>/browser. Only that explicitly public subtree is projected as web/js/<logical-name>; absent subtree means no browser export. Host mounts /js/<name>/<asset> from m_JS_WEB_DIR; validate name/path, realpath containment within public subtree, MIME and cache/authorization as appropriate. For classic scripts use explicit file URLs; browser ESM import map maps explicit package entry and subpath prefix to those URLs (no guessing package.json Node conditions). Electron renderer uses same explicit public assets via its host/protocol; retain sandbox and context isolation. No raw filesystem/JS_PATH exposure.
