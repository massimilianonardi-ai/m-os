#!/bin/sh
# Run from any directory: sh .github/scripts/runtime-stream-test.sh [checkout]
set -eu
root=${1:-$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd -P)}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' 0
trap 'exit 130' HUP INT TERM
# Use exact source in a minimal sender, with a clean receiving environment.
mkdir -p "$work/sender/sys/lib" "$work/receiver"
cp "$root/sys/lib/m.runtime.lib.sh" "$root/sys/lib/loadlib-inject-stream.lib.sh" "$work/sender/sys/lib/"
m_SYS_LIB_DIR="$work/sender/sys/lib"
. "$m_SYS_LIB_DIR/m.runtime.lib.sh"
. "$m_SYS_LIB_DIR/loadlib-inject-stream.lib.sh"
cat > "$m_SYS_LIB_DIR/first.lib.sh" <<'LIB'
first() { printf '%s\n' first; }
LIB
cat > "$work/second 'lib.sh" <<'LIB'
loadsyslib first || return
second() { first; printf '%s\n' second; }
LIB
: > "$work/empty"
cat > "$work/demo" <<'CMD'
#!/bin/sh
. "${m_RUNTIME_LIB:?m: environment not initialized}" || exit 2
m_runtime_ready || exit 3
loadlib sys/sh/second || exit 4
[ "$#" -eq 4 ] && [ "$1" = 'hello world' ] && [ "$2" = '' ] && [ "$3" = "a'b" ] && [ "$4" = '$(not executed)' ] || exit 5
[ "$(second)" = 'first
second' ] || exit 6
[ "$(lang absent message)" = absent.message ] || exit 8
[ -z "${m_ROOT-}" ] && [ -z "${m_LIB_DIR-}" ] || exit 9
sh -c '[ -z "${m_RUNTIME_LIB+x}" ]' || exit 10
[ "$(quote "")" = "''" ] || exit 11
printf '%s\n' DEMO
changed=1
cd /
exit 7
CMD
cat > "$work/fail-lib" <<'LIB'
return 19
LIB
printf 'if\n' > "$work/broken"
expect_failure()
{
  expected=$1; shift
  status=0
  loadlib_inject_stream "$@" < /dev/null > "$work/invalid" 2> "$work/errors" || status=$?
  [ "$status" -eq "$expected" ] && [ ! -s "$work/invalid" ]
}
expect_failure 1 --
expect_failure 1 --invalid
expect_failure 1 ../first
expect_failure 1 first --library first "$work/empty"
expect_failure 1 --command quote "$work/empty"
expect_failure 1 --command run_demo "$work/demo" --command run_demo "$work/demo"
expect_failure 2 missing
expect_failure 2 --library missing "$work/absent"
# Syntax errors are detected by the receiving shell, not by staging the stream.
loadlib_inject_stream -- "$work/broken" < /dev/null > "$work/broken.sh"
loadlib_inject_stream --library bad "$work/fail-lib" < /dev/null > "$work/fail.sh"
loadlib_inject_stream --library empty "$work/empty" first --library second "$work/second 'lib.sh" --command run_demo "$work/demo" -- "$work/demo" 'hello world' '' "a'b" '$(not executed)' < /dev/null > "$work/one.sh"
loadlib_inject_stream first --library second "$work/second 'lib.sh" --command run_demo "$work/demo" -- "$work/demo" 'hello world' '' "a'b" '$(not executed)' > "$work/multi.sh" <<'CONT'
[ "$?" -eq 7 ] || exit 12
before=$PWD
for i in 1 2; do
  status=0
  run_demo 'hello world' '' "a'b" '$(not executed)' || status=$?
  [ "$status" -eq 7 ] || exit 13
done
[ "${changed-}" = '' ] && [ "$PWD" = "$before" ] || exit 14
status=0
loadsyslib missing || status=$?
[ "$status" -eq 2 ] || exit 15
status=0
loadlib second || status=$?
[ "$status" -eq 2 ] || exit 16
log info stream verified || exit 17
printf '%s\n' PASS
CONT
loadlib_inject_stream < /dev/null > "$work/empty.sh"
# Do not release continuation input until the receiver has executed the command.
# The bounded wait makes a buffered/staged generator fail instead of deadlocking.
# Only the test fixture uses files for synchronization; the generator does not.
printf '%s\n' 'printf "%s\n" STARTED' > "$work/live"
for shell in sh dash bash ash; do
  shell_path=$(command -v "$shell") || continue
  : > "$work/live-out"
  (
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
      if grep -qx STARTED "$work/live-out"; then
        printf '%s\n' 'printf "%s\n" CONTINUED'
        exit 0
      fi
      sleep 1
    done
    printf '%s\n' 'exit 97'
  ) | loadlib_inject_stream -- "$work/live" | env -i PATH=/usr/bin:/bin "$shell_path" > "$work/live-out"
  [ "$(cat "$work/live-out")" = 'STARTED
CONTINUED' ]
  printf 'PASS live stream before EOF: %s\n' "$shell"
done
# A late syntax error does not roll back an already executed command.
loadlib_inject_stream -- "$work/live" > "$work/late-broken.sh" <<'CONT'
if
CONT
# Prove runtime and explicit source files are not accessible to the receiver.
rm -rf "$work/sender" "$work/demo" "$work/second 'lib.sh" "$work/empty" "$work/fail-lib" "$work/broken"
cd "$work/receiver"
for shell in sh dash bash ash; do
  shell_path=$(command -v "$shell") || continue
  status=0
  env -i PATH=/usr/bin:/bin "$shell_path" < "$work/one.sh" > "$work/out" || status=$?
  [ "$status" -eq 7 ]
  [ "$(cat "$work/out")" = DEMO ]
  env -i PATH=/usr/bin:/bin m_RUNTIME_LIB=/invalid m_ROOT=/invalid "$shell_path" < "$work/multi.sh" > "$work/out" 2> "$work/log"
  [ "$(cat "$work/out")" = 'DEMO
DEMO
DEMO
PASS' ]
  grep 'stream.verified' "$work/log" >/dev/null
  status=0
  env -i PATH=/usr/bin:/bin "$shell_path" < "$work/fail.sh" || status=$?
  [ "$status" -eq 19 ]
  if env -i PATH=/usr/bin:/bin "$shell_path" < "$work/broken.sh" 2> "$work/errors"; then
    printf '%s\n' 'Invalid source unexpectedly accepted' >&2
    exit 1
  fi
  if env -i PATH=/usr/bin:/bin "$shell_path" < "$work/late-broken.sh" > "$work/out" 2> "$work/errors"; then
    printf '%s\n' 'Invalid continuation unexpectedly accepted' >&2
    exit 1
  fi
  [ "$(cat "$work/out")" = STARTED ]
  env -i PATH=/usr/bin:/bin "$shell_path" < "$work/empty.sh"
  printf 'PASS stream: %s\n' "$shell"
done
