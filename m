#!/bin/sh
#-0dlfg05t09dfgk0-#

# realpath is a prerequisite
# never hardlink

# detect implicit sourcing in bash
if [ -n "${BASH_VERSION-}" ] && { { [ -n "${BASH_SOURCE-}" ] && [ "$BASH_SOURCE" != "$0" ]; } || (return 0 2>/dev/null); }
then
  printf '%s\n' 'm: sourcing not allowed (bash sourcing)!' >&2
  return 1 2>/dev/null || exit 2
fi

# bootstrap identity check in case this file is erroneously sourced by another script ($0 is that script in such case)
if ! (IFS= read -r _m_line && [ "$_m_line" = '#!/bin/sh' ] && IFS= read -r _m_line && [ "$_m_line" = '#-0dlfg05t09dfgk0-#' ]) < "$0"
then
  printf '%s\n' 'm: sourcing not allowed (unexpected entry point)!' >&2
  return 1 2>/dev/null || exit 3
fi

# another redundant guard againt erroneus sourcing
( unset -v m_BOOTSTRAP_BIN m_ROOT ) 2>/dev/null || { printf '%s\n' 'm: sourcing not allowed (readonly m_BOOTSTRAP_BIN m_ROOT)!' >&2; return 1 2>/dev/null || exit 4; }

# from this point safe paradigm return || exit is no longer necessary: sourcing prevention is reasonably checked

# bootstrap resolution
m_BOOTSTRAP_BIN="$(command -p realpath -- "$0" && printf -- '%s' "x")" || exit 5
m_BOOTSTRAP_BIN="${m_BOOTSTRAP_BIN%
x}"

# root resolution
m_ROOT="${m_BOOTSTRAP_BIN%/*}"
[ -n "$m_ROOT" ] || m_ROOT="/"

# explicit check of root access (redundant)
(cd -- "$m_ROOT" 2>/dev/null) || { printf -- '%s\n' 'm: bootstrap dir error' >&2; exit 6; }

export -- m_BOOTSTRAP_BIN m_ROOT || exit 7
readonly -- m_BOOTSTRAP_BIN m_ROOT || exit 8

# error checking only for execution, not existence or readability
. "$m_ROOT/sys/lib/m.runtime.lib.sh" || exit 9
. "$m_ROOT/sys/lib/m.environment.lib.sh" || exit 10

if [ "$#" -eq 0 ]
then
  shell
  exit "$?"
else
  exec "$@"
fi
