#!/bin/sh
#-0dlfg05t09dfgk0-#

# realpath is a prerequisite
# never hardlink

# detect implicit sourcing in bash
if [ -n "${BASH_VERSION-}" ] && { { [ -n "${BASH_SOURCE-}" ] && [ "$BASH_SOURCE" != "$0" ]; } || (return 0 2>/dev/null); }
then
  printf '%s\n' 'm: implicit sourcing; set m_LOAD_MODE=lib' >&2
  return 1 2>/dev/null || exit 1
fi

# bootstrap identity check in case this file is erroneously sourced by another script ($0 is that script in such case)
if ! (IFS= read -r _m_line && [ "$_m_line" = '#!/bin/sh' ] && IFS= read -r _m_line && [ "$_m_line" = '#-0dlfg05t09dfgk0-#' ]) < "$0"
then
  printf '%s\n' 'm: unexpected entry point; set m_LOAD_MODE=lib before sourcing' >&2
  unset _m_load_mode
  return 1 2>/dev/null || exit 1
fi

# check against previous bootstrap and root definitions
[ -n "$m_BOOTSTRAP_BIN" ] || [ -n "$m_ROOT" ] || ( unset -v m_BOOTSTRAP_BIN m_ROOT ) 2>/dev/null || { printf '%s\n' 'm: load mode exec requires writable bootstrap variables' >&2; return 1 2>/dev/null || exit 1; }

# bootstrap resolution
m_BOOTSTRAP_BIN="$(command -p realpath -- "$0" && printf -- '%s' "x")" || exit 1
m_BOOTSTRAP_BIN="${m_BOOTSTRAP_BIN%
x}"

# root resolution
m_ROOT="${m_BOOTSTRAP_BIN%/*}"
[ -n "$m_ROOT" ] || m_ROOT="/"

(cd -- "$m_ROOT" 2>/dev/null) || { printf -- '%s\n' 'bootstrap dir error' >&2; unset _m_load_mode; return 1 2>/dev/null || exit 1; }

export -- m_BOOTSTRAP_BIN m_ROOT || exit 2
readonly -- m_BOOTSTRAP_BIN m_ROOT || exit 3

. "$m_ROOT/sys/lib/m.runtime.lib.sh" || exit 4
. "$m_ROOT/sys/lib/m.environment.lib.sh" || exit 5
