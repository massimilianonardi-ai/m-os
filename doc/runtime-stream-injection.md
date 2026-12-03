# Runtime stream injection

## Objective and accepted architecture

Restore the m-core source-only generator independently of rsudo. D01–D06
approved: preserve native exec and the three physical bootstrap modes; use
the existing runtime source, a non-exported readonly /dev/null binding,
explicit in-memory loaders, eager ordered libraries, isolated command
subshells and sender-side staging/syntax validation.

## Components and flow

    physical sender -> loadlib_inject_stream -> complete POSIX source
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
caller-supplied libraries. Source is trusted; shell syntax checks are not a
sandbox. No rsudo or SSH integration in this milestone.

## Tests and verification

- runtime-stream-test.sh: actual runtime/generator, clean receiver after
  deleting sender sources, explicit and bare references, dependency,
  empty source, repeated commands, quoted argv, no inherited runtime
  binding, status propagation, continuation, isolation, unknown/duplicate
  names, invalid source syntax, logging and no output on validation failure.
- runtime-physical-test.sh: real bootstrap files in a relocatable minimal
  no-core fixture, native nested exec and status, repeated lib load,
  interactive startup, generator from a physical runtime, language lookup.
- Workflow m-runtime-stream.yml: Linux and macOS runners, available shells.

Local fixture checks passed Linux sh/dash/bash/BusyBox ash. Full installed
core/context regression and actual remote transport are separate acceptance
checks; no claim of macOS/Windows or CI success before observed results.

## Reproduce

From repository root:

    sh .github/scripts/runtime-stream-test.sh
    sh .github/scripts/runtime-physical-test.sh

The minimal receiver tests do not require m-os to be installed.
