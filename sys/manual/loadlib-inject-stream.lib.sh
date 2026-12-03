NAME
    loadlib-inject-stream.lib.sh - generate an autonomous POSIX shell stream

SYNOPSIS
    loadsyslib loadlib-inject-stream

    loadlib_inject_stream
        [REFERENCE | --library REFERENCE LOCAL_SOURCE |
         --command NAME LOCAL_SOURCE]...
        [-- COMMAND_SOURCE [ARG...]]

DESCRIPTION
    Run the generator inside a physical m runtime. It emits the current
    m.runtime.lib.sh, minimal in-memory environment, explicitly chosen
    libraries, named commands, one optional one-shot command, and optional
    non-TTY stdin as shell source. It neither transports nor executes output.

    Bare references resolve relative to m_SYS_LIB_DIR with .lib.sh appended.
    --library selects a readable regular file under an explicit logical
    reference. Relative references contain ASCII letters, digits, underscore,
    dot, hyphen and slash, without empty, dot, dot-dot or hyphen-led components.
    Duplicate references and command names are rejected.

    The receiver loads all registered libraries in caller order. loadsyslib
    REF resolves only registered sources; loadlib sys/sh/REF is the historical
    alias. Both return 1 for invalid arity, 2 for missing references, otherwise
    the library status. Repeated loads are permitted. Libraries are wrapped
    in ordinary functions; they must not depend on physical dot-source paths.
    The caller owns dependency order, repeated-source behavior and library
    namespace collisions. There is no dependency discovery.

    --command creates a named POSIX function executing the source in a
    subshell each time. Names must be portable identifiers, excluding shell
    reserved words, builtins, runtime and generator names. -- executes one
    source in a private subshell with its original argument vector. Exit
    and exec, directory changes, variable/function assignments and traps in
    that subshell do not mutate the containing shell. External side effects
    are not isolated. A final one-shot command returns its original status;
    appended code can observe it through $?. Non-TTY stdin is continuation
    source, not runtime input. Redirect /dev/null when no continuation is wanted.
    Use an ordinary fresh shell (not an existing initialized m shell, not
    sh -e when continuation must observe a nonzero command status).

    The receiver needs no m installation or temporary files. Its runtime
    binding is non-exported readonly m_RUNTIME_LIB=/dev/null, so standard
    prologues are no-ops in the current interpreter. m_runtime_ready with
    no argument succeeds; with a physical bootstrap argument it fails.
    Core, context and physical environment are not loaded; inherited
    bootstrap and locale-path bindings are cleared, PATH is not changed.
    Independent external child shells do not inherit runtime functions.
    The runtime's lang fallback is domain.message when resources are absent.

    The sender preflights references, command names and source readability,
    then emits directly to stdout as each source is read. No temporary file
    or complete-stream buffer is used. A receiving shell can execute
    complete statements while continuation input is still open. Shell syntax
    errors are detected by the receiver; later syntax, read, write or
    transport failures may occur after earlier statements have executed.
    No transactional rollback is provided. Check producer and receiver
    statuses separately when required; POSIX pipeline status is normally
    the last command's status. Sources are trusted, not sandboxed.

RETURN STATUS
    0  Generated successfully.
    1  Invalid arguments, references, reserved or duplicate names.
    2  Unreadable or missing source.
    3  Quoting, source read, input or output failure.

EXAMPLE
    loadsyslib loadlib-inject-stream
    loadlib_inject_stream <<'EOF' | env -i PATH=/usr/bin:/bin sh
    quote "hello world" ""
    printf '\n'
    EOF

TESTS
    sh .github/scripts/runtime-stream-test.sh
    sh .github/scripts/runtime-physical-test.sh

SEE ALSO
    m, shell
