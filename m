#!/bin/sh

# never source this file
# realpath is a prerequisite
# never hardlink
# - I percorsi di installazione non terminano con caratteri newline, che verrebbero rimossi dalla command substitution.

m_BOOTSTRAP_BIN="$(command -p realpath -- "$0"; printf -- '%s' "x")" || exit 1
m_BOOTSTRAP_BIN="${cmd%
x}"

m_ROOT="${_m_bin%/*}"

export -- m_BOOTSTRAP_BIN m_ROOT || exit 2
readonly -- m_BOOTSTRAP_BIN m_ROOT || exit 3

. "$m_ROOT/sys/lib/m.runtime.lib.sh" || exit 4
. "$m_ROOT/sys/lib/m.environment.lib.sh" || exit 5
