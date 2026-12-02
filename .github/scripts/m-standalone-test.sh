#!/usr/bin/env bash
# Standalone bootstrap acceptance tests. Run from any directory:
# bash .github/scripts/m-standalone-test.sh [path-to-m]
# Each assertion runs in an isolated subshell; continue after failures.

set -u

source_m=$(realpath "${1:-./m}") || exit 2
work=$(mktemp -d) || exit 2
trap 'rm -rf -- "$work"' EXIT
work=$(realpath "$work") || exit 2

for name in ${!m_@} ${!_m_@}
do
  unset "$name"
done
unset ENV BASH_ENV
mkdir -p "$work/home" "$work/a/sys" "$work/b/sys" "$work/space dir" || exit 2
export HOME="$work/home" TERM=xterm
for dir in "$work" "$work/a" "$work/b" "$work/space dir"
do
  cp "$source_m" "$dir/m" && chmod +x "$dir/m" || exit 2
done
M="$work/m"
A="$work/a/m"
B="$work/b/m"
export M A B
cat > "$work/a/sys/env" <<'EOF'
m_TEST_COUNT=$((${m_TEST_COUNT:-0} + 1))
export m_TEST_COUNT
export TEST_A=OK
EOF
cat > "$work/b/sys/env" <<'EOF'
export TEST_B=OK
EOF

pass=0 fail=0 skip=0
run()
{
  label=$1
  shift
  printf '\n=== %s ===\n' "$label"
  if ( "$@" )
  then
    printf 'PASS %s\n' "$label"
    pass=$((pass + 1))
  else
    printf 'FAIL %s\n' "$label"
    fail=$((fail + 1))
  fi
}
expect_status()
{
  local expected=$1 status
  shift
  "$@"
  status=$?
  [ "$status" -eq "$expected" ] || {
    printf 'Expected status %s, got %s\n' "$expected" "$status" >&2
    return 1
  }
}
skip_test()
{
  printf 'SKIP %s\n' "$1"
  skip=$((skip + 1))
}

run "T02 direct executor" test "$("$M" printf '%s|%s' 'hello world' 'a*b')" = 'hello world|a*b'
run "T02 nested executor" test "$("$M" "$M" "$M" printf '%s' OK)" = OK
run "T02 exit status" bash -c '"$M" sh -c "exit 37"; [ "$?" -eq 37 ]'
run "T03 environment and root" "$M" sh -eu -c '
  [ "$m_BOOTSTRAP_BIN" = "$M" ] &&
  [ "$m_ROOT" = "${M%/*}" ] &&
  [ "$m_SYS_DIR" = "$m_ROOT/sys" ] &&
  [ "${m_LOAD_MODE+x}${_m_load_mode+x}" = "" ]
'
run "T11/T13 prefix idempotence" bash -c '
  p1=$("$M" sh -c "printf %s \"\$PATH\"") &&
  p2=$("$M" "$M" sh -c "printf %s \"\$PATH\"") &&
  p3=$("$M" "$M" "$M" sh -c "printf %s \"\$PATH\"") &&
  [ "$p1" = "$p2" ] && [ "$p2" = "$p3" ]
'
run "T12 standalone clean environment" env -i PATH=/usr/bin:/bin M="$M" "$M" sh -eu -c '
  [ "$m_BOOTSTRAP_BIN" = "$M" ] &&
  m_LOAD_MODE=lib &&
  . "$m_BOOTSTRAP_BIN" &&
  command -v quote &&
  [ "$(quote "hello world")" = "'\''hello world'\''" ]
'
run "T14 sys/env single load" "$A" "$A" "$A" sh -eu -c '
  [ "$m_TEST_COUNT" -eq 1 ] &&
  [ "$m_SYS_ENV_FILE_LOADED" = "$m_SYS_ENV_FILE" ]
'
run "T15 distinct installations" "$A" "$B" sh -eu -c '
  [ "$TEST_A" = OK ] &&
  [ "$TEST_B" = OK ] &&
  [ "$m_SYS_ENV_FILE_LOADED" = "$m_SYS_ENV_FILE" ]
'
run "T16 path with spaces" test "$("$work/space dir/m" printf '%s' OK)" = OK
if ln -s "$M" "$work/m-link" 2>/dev/null && [ -L "$work/m-link" ]
then
  run "T17 symlink root" "$work/m-link" sh -eu -c '[ "$m_BOOTSTRAP_BIN" = "$M" ]'
  run "T17 PATH discovery" env PATH="$work:$PATH" m-link sh -eu -c '[ "$m_BOOTSTRAP_BIN" = "$M" ]'
else
  skip_test "T17 real symlinks unavailable"
fi
if ln "$M" "$work/m-hard" 2>/dev/null && [ "$M" -ef "$work/m-hard" ]
then
  run "T18 hard link" test "$("$work/m-hard" printf '%s' OK)" = OK
else
  skip_test "T18 hard links unavailable"
fi
run "T19 invalid load mode" bash -c 'm_LOAD_MODE=invalid "$M" printf "UNEXPECTED"; [ "$?" -eq 1 ]'

# BusyBox must see the basename ash for shell() dispatch.
if ! command -v ash >/dev/null 2>&1 && command -v busybox >/dev/null 2>&1
then
  mkdir -p "$work/interpreters"
  if ln -s "$(command -v busybox)" "$work/interpreters/ash" 2>/dev/null
  then
    export PATH="$work/interpreters:$PATH"
  fi
fi

for name in bash sh dash ash
do
  s=$(command -v "$name") || { skip_test "$name unavailable (interpreter tests)"; continue; }
  printf '\nInterpreter: %s (%s)\n' "$name" "$s"
  run "T01 $name syntax" "$s" -n "$M"
  run "T02 $name explicit executor" test "$("$s" "$M" printf '%s' OK)" = OK
  run "T05 $name external library" "$s" -c '
    m_BOOTSTRAP_BIN=$M
    m_ROOT=${M%/*}
    m_LOAD_MODE=lib
    . "$M" || exit 1
    command -v quote &&
    [ "${m_LOAD_MODE+x}${_m_load_mode+x}" = "" ] &&
    [ "$(quote "hello world")" = "'\''hello world'\''" ]
  '
  run "T06/T07/T10 $name internal strict library and reload" "$A" "$s" -eu -c '
    [ "$m_TEST_COUNT" -eq 1 ]
    if command -v quote >/dev/null 2>&1; then exit 1; fi
    m_LOAD_MODE=lib
    . "$m_BOOTSTRAP_BIN"
    command -v quote
    old_PATH=$PATH
    m_LOAD_MODE=lib
    . "$m_BOOTSTRAP_BIN"
    [ "$PATH" = "$old_PATH" ]
    [ "$m_TEST_COUNT" -eq 1 ]
    [ "${m_LOAD_MODE+x}${_m_load_mode+x}" = "" ]
    ! ( unset -v m_BOOTSTRAP_BIN m_ROOT ) 2>/dev/null
  '
  run "T10 $name first strict source with sys/env" "$s" -eu -c '
    m_BOOTSTRAP_BIN=$A
    m_ROOT=${A%/*}
    m_LOAD_MODE=lib
    . "$A"
    [ "$m_TEST_COUNT" -eq 1 ]
    [ "$m_SYS_ENV_FILE_LOADED" = "$m_SYS_ENV_FILE" ]
  '
  run "T08 $name accidental external source" expect_status 42 "$s" -c '
    set -- /bin/echo "UNEXPECTED EXECUTION"
    . "$M"
    rc=$?
    printf "Caller alive; status=%s\n" "$rc"
    [ "$rc" -eq 1 ] || exit 1
    exit 42
  '
  run "T09 $name accidental internal source" expect_status 42 "$M" "$s" -c '
    m_LOAD_MODE=lib
    . "$m_BOOTSTRAP_BIN" || exit 1
    set -- /bin/echo "UNEXPECTED EXECUTION"
    . "$m_BOOTSTRAP_BIN"
    rc=$?
    printf "Caller alive; status=%s\n" "$rc"
    [ "$rc" -eq 1 ] || exit 1
    exit 42
  '
  run "T19 $name inconsistent root" "$s" -c '
    m_BOOTSTRAP_BIN=$M
    m_ROOT=/invalid-root
    m_LOAD_MODE=lib
    . "$M"
    [ "$?" -eq 1 ]
  '
  run "T04 $name interactive launcher" env SHELL="$s" "$A" "$s" -c '
    m_LOAD_MODE=lib
    . "$m_BOOTSTRAP_BIN" || exit 1
    shell -ic "
      case \$- in *i*) : ;; *) exit 1 ;; esac
      command -v quote && command -v log && command -v shell &&
      [ \"\${m_LOAD_MODE+x}\${_m_load_mode+x}\" = \"\" ] &&
      [ \"\$m_TEST_COUNT\" -eq 1 ] &&
      \"\$m_BOOTSTRAP_BIN\" printf \"%s\n\" OK
    "
  '
  # Verify the default no-argument entrypoint under a real Unix PTY.
  case "$(uname -s)" in
    Linux|Darwin)
      if command -v python3 >/dev/null 2>&1
      then
        run "T04 $name default terminal entrypoint" env SHELL="$s" python3 - <<'PY'
import errno
import os
import pty
import select
import signal
import sys
import time

pid, fd = pty.fork()
if pid == 0:
    os.execv(os.environ["A"], [os.environ["A"]])

try:
    os.write(fd, b'case "$-" in *i*) : ;; *) exit 1 ;; esac; command -v quote >/dev/null && command -v log >/dev/null && [ "${m_LOAD_MODE+x}${_m_load_mode+x}" = "" ] && [ "$m_TEST_COUNT" = 1 ] && exit 42; exit 1\n')
    deadline = time.monotonic() + 15
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0 or not select.select([fd], [], [], max(0, remaining))[0]:
            os.kill(pid, signal.SIGKILL)
            os.waitpid(pid, 0)
            sys.exit("PTY bootstrap timed out")
        try:
            data = os.read(fd, 4096)
        except OSError as e:
            if e.errno != errno.EIO:
                raise
            break
        if not data:
            break
        sys.stdout.buffer.write(data)
        sys.stdout.buffer.flush()
    _, status = os.waitpid(pid, 0)
    sys.exit(0 if os.WIFEXITED(status) and os.WEXITSTATUS(status) == 42 else 1)
finally:
    os.close(fd)
PY
      else
        skip_test "T04 $name Python PTY unavailable"
      fi
    ;;
    *) skip_test "T04 $name Unix PTY unavailable; explicit interactive test above" ;;
  esac
  # Known open contract: noninteractive launch may not consume the marker.
  run "T20 $name noninteractive launcher marker" env SHELL="$s" "$M" "$s" -c '
    m_LOAD_MODE=lib
    . "$m_BOOTSTRAP_BIN" || exit 1
    shell -c "[ \"\${m_LOAD_MODE+x}\" = \"\" ]"
  '
  if [ "$name" != bash ]
  then
    run "T21 $name original ENV unset" env SHELL="$s" "$M" "$s" -c '
      unset ENV
      m_LOAD_MODE=lib
      . "$m_BOOTSTRAP_BIN" || exit 1
      shell -ic "[ \"\${ENV+x}\" = \"\" ]"
    '
    run "T21 $name original ENV file" env SHELL="$s" "$M" "$s" -c '
      ENV="$HOME/original-env"
      printf "%s\n" "export TEST_ORIGINAL_ENV=OK" > "$ENV"
      export ENV
      m_LOAD_MODE=lib
      . "$m_BOOTSTRAP_BIN" || exit 1
      shell -ic "[ \"\$TEST_ORIGINAL_ENV\" = OK ] && [ \"\$ENV\" = \"\$HOME/original-env\" ]"
    '
  fi
done

printf '\nSUMMARY: PASS=%s FAIL=%s SKIP=%s\n' "$pass" "$fail" "$skip"
[ "$fail" -eq 0 ]
