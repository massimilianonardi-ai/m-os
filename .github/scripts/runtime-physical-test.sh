#!/bin/sh
# Validate the actual bootstrap and startup files in a relocatable no-core fixture.
set -eu
root=${1:-$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd -P)}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' 0
trap 'exit 130' HUP INT TERM
fixture="$work/root with space"
mkdir -p "$fixture/sys/lib" "$fixture/sys/bin" "$fixture/sys/shell/bash" "$fixture/sys/shell/sh" "$work/home"
cp "$root/m" "$fixture/m"
for file in m.runtime m.environment runtime-loader loadlib-inject-stream; do
  cp "$root/sys/lib/$file.lib.sh" "$fixture/sys/lib/"
done
cp "$root/sys/bin/shell" "$fixture/sys/bin/"
cp "$root/sys/shell/bash/bashrc" "$fixture/sys/shell/bash/"
cp "$root/sys/shell/sh/env" "$fixture/sys/shell/sh/"
chmod +x "$fixture/m" "$fixture/sys/bin/shell"
ln -s "$fixture/m" "$work/m-link"
status=0
"$work/m-link" "$fixture/m" sh -c 'exit 42' || status=$?
[ "$status" -eq 42 ]
"$fixture/m" sh -c '
  . "$m_RUNTIME_LIB" || exit 1
  . "$m_RUNTIME_LIB" || exit 2
  exist_function quote || exit 3
  m_runtime_ready "$m_BOOTSTRAP_BIN" || exit 4
  loadsyslib loadlib-inject-stream || exit 5
  loadlib_inject_stream < /dev/null
' > "$work/stream"
env -i PATH=/usr/bin:/bin sh < "$work/stream"
for shell in sh dash bash ash; do
  shell_path=$(command -v "$shell") || continue
  env -i PATH=/usr/bin:/bin TERM=xterm HOME="$work/home" SHELL="$shell_path" "$fixture/m" shell -ic '
    exist_function quote || exit 1
    . "$m_RUNTIME_LIB" || exit 2
    loadsyslib loadlib-inject-stream || exit 3
    echo OK; exit 0
  ' > "$work/out" 2> "$work/err" || { cat "$work/err" >&2; exit 1; }
  grep -qx OK "$work/out"
  printf 'PASS physical shell: %s\n' "$shell"
done
mkdir -p "$work/lang/demo"
printf '%s\n' physical > "$work/lang/demo/message"
m_LANG_CURRENT_DIR="$work/lang" sh -c '. "$1"; [ "$(lang demo message)" = physical ] && [ "$(lang missing message)" = missing.message ]' sh "$fixture/sys/lib/m.runtime.lib.sh"
printf '%s\n' 'PASS physical exec/lib/lang and exec-to-stream'
