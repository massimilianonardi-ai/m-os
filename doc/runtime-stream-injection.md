# Runtime stream injection

## Objective and accepted architecture

Restore the m-core source-only generator independently of rsudo. D01–D06
approved, D06 corrected by operator: preserve native exec and the three physical bootstrap modes; use
the existing runtime source, a non-exported readonly /dev/null binding,
explicit in-memory loaders, eager ordered libraries, isolated command
subshells, preflight validation and direct progressive stdout without staging.

## Components and flow

    physical sender -> loadlib_inject_stream -> progressive POSIX source
        -> fresh receiver -> runtime -> memory loaders -> libraries
        -> named commands -> optional one-shot -> stdin continuation

The generator lives in sys/lib/loadlib-inject-stream.lib.sh. The only shared
runtime change is safe language fallback when path variables are absent.
The physical environment, startup hooks, native exec, core and context are
unchanged. The caller selects all library sources. No filesystem-backed
loader, physical environment or package resolution is provided on receiver.

## Interface and compatibility

See sys/manual/loadlib-inject-stream.lib.sh for grammar, status codes and
caller responsibilities. Historical reference implementation:
m-core 9c8e36e45e3b405f763c770c7b6d4cfeac93dab1,
lib/sys/sh/loadlib-inject-stream.lib.sh. Keep legacy loadlib sys/sh/REF
as an alias of loadsyslib REF for registered system libraries. The generator
does not introspect arbitrary source bodies or ensure namespace safety for
caller-supplied libraries. Source is trusted, not sandboxed. The original
m-core parser, variable names, argument quoting and emission flow are retained;
only runtime, path, loader and validation adaptations were applied. No temporary
staging or full-stream memory buffering. Receiver detects syntax errors; prior
execution is not undone by a later failure. No rsudo or SSH integration.

## Tests and verification

- runtime-stream-test.sh: actual runtime/generator, clean receiver after
  deleting sender sources, explicit and bare references, dependency,
  empty source, repeated commands, quoted argv, no inherited runtime
  binding, status propagation, continuation, isolation, unknown/duplicate
  names, receiver syntax errors, logging and no output on preflight failure.
  A bounded producer/receiver handshake holds continuation stdin open until
  the receiver prints STARTED; verifies execution before EOF and continuation
  afterward. A late syntax error test verifies prior command execution.
- runtime-physical-test.sh: real bootstrap files in a relocatable minimal
  no-core fixture, native nested exec and status, repeated lib load,
  interactive startup, generator from a physical runtime, language lookup.
- Workflow m-runtime-stream.yml: Linux and macOS runners, available shells.

Corrected generator and tests passed Linux sh/dash/bash/BusyBox ash in a
minimal checkout fixture; stream tests repeated with sh/Bash/ash senders.
Negative control using prior staged generator did not execute before EOF;
corrected generator did. Full operator checkout regression for this revision
remains to be run. No claim of macOS/Windows, CI or remote transport success.

## Reproduce

From repository root:

    sh .github/scripts/runtime-stream-test.sh
    sh .github/scripts/runtime-physical-test.sh

The minimal receiver tests do not require m-os to be installed.
