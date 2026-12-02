#!/bin/sh
#-0dlfg05t09dfgk0-#

#-------------------------------------------------------------------------------
# FUNDAMENTAL FUNCTIONS
#-------------------------------------------------------------------------------

readpathce()
{
  [ "$#" -eq 2 ] && [ -n "$1" ] && [ -n "$2" ] && [ "$1" != "PATH" ] || return 1

  case "$1" in "" | [0-9]* | *[!a-zA-Z0-9_]*) return 2 ;; esac

  eval $1=''

  set -- "$1" "$(
    set -eu
    shift
    if [ "${1#*/}" != "$1" ]
    then
      cmd="$1"
    else
      cmd="$(command -v -- "$1" 2>/dev/null; printf -- '%s' "x")"; cmd="${cmd%
x}"
    fi
    [ -e "$cmd" ] || exit 1
    cmd="$(command -p -- realpath -- "$cmd" 2>/dev/null; printf -- '%s' "x")"
    cmd="${cmd%
x}"
    [ -e "$cmd" ] || exit 1
    printf -- '%s' "${cmd}x"
  )"

  set -- "$1" "${2%x}"
  [ -n "$2" ] || return 3

  eval $1='$2'
}

export_readonly()
{
  while [ "$#" -gt "0" ]
  do
    export -- "$1" || return 1
    readonly -- "$1" || return 2
    shift
  done
}

#-------------------------------------------------------------------------------
# LOAD MODE & ROOT RESOLUTION
#-------------------------------------------------------------------------------

: "${m_LOAD_MODE:=exec}"

case "$m_LOAD_MODE" in
  exec)
    # Detect implicit sourcing in Bash.
    if [ -n "${BASH_VERSION-}" ] && { { [ -n "${BASH_SOURCE-}" ] && [ "$BASH_SOURCE" != "$0" ]; } || (return 0 2>/dev/null); }
    then
      printf '%s\n' 'm: implicit sourcing; set m_LOAD_MODE=lib' >&2
      unset m_LOAD_MODE
      return 1 2>/dev/null || exit 1
    fi

    # root resolution
    [ -n "$m_BOOTSTRAP_BIN" ] || ( unset m_BOOTSTRAP_BIN ) 2>/dev/null || { printf '%s\n' 'm: load mode exec m_BOOTSTRAP_BIN already defined and/or readonly' >&2; return 1 2>/dev/null || exit 1; }
    readpathce m_BOOTSTRAP_BIN "$0" && [ -f "$m_BOOTSTRAP_BIN" ] || { printf -- '%s\n' 'bootstrap bin resolution error' >&2; return 1 2>/dev/null || exit 1; }

    m_ROOT="${m_BOOTSTRAP_BIN%/*}"
    [ -n "$m_ROOT" ] || m_ROOT=/

    (cd -- "$m_ROOT" 2>/dev/null) || { printf -- '%s\n' 'bootstrap dir error' >&2; return 1 2>/dev/null || exit 1; }
  ;;

  lib | shell)
    if [ -z "${m_BOOTSTRAP_BIN-}" ] || [ -z "${m_ROOT-}" ] || [ "$m_ROOT" != "${m_BOOTSTRAP_BIN%/*}" ]
    then
      printf '%s\n' 'm: load mode lib|shell requires m_BOOTSTRAP_BIN to be defined and coherent with m_ROOT' >&2
      return 1 2>/dev/null || exit 1
    fi
  ;;

  *)
    printf '%s\n' 'm: invalid load mode' >&2
    unset m_LOAD_MODE
    return 1 2>/dev/null || exit 1
  ;;
esac

#-------------------------------------------------------------------------------
# BOOTSTRAP IDENTITY CHECK
#-------------------------------------------------------------------------------

if ! (IFS= read -r _m_line && [ "$_m_line" = '#!/bin/sh' ] && IFS= read -r _m_line && [ "$_m_line" = '#-0dlfg05t09dfgk0-#' ]) < "$m_BOOTSTRAP_BIN"
then
  printf '%s\n' 'm: unexpected entry point; set m_LOAD_MODE=lib before sourcing' >&2
  unset m_LOAD_MODE _m_path
  return 1 2>/dev/null || exit 1
fi

#-------------------------------------------------------------------------------
# RUNTIME ALREADY LOADED
#-------------------------------------------------------------------------------

if [ "$m_LOAD_MODE" = lib ] && [ "$(command -v _m_runtime_ready 2>/dev/null)" = "_m_runtime_ready" ] && _m_runtime_ready "$m_BOOTSTRAP_BIN"
then
  unset m_LOAD_MODE _m_path
  return 0
fi

#-------------------------------------------------------------------------------
# FUNCTIONS
#-------------------------------------------------------------------------------

loadlib()
{
  [ "$#" -eq 1 ] || return 1

  set -- "$m_LIB_DIR/${1}.lib.sh"
  [ -f "$1" ] && [ -r "$1" ] || return 2

  . "$1"
}

loadsyslib()
{
  [ "$#" -eq 1 ] || return 1

  loadlib "sys/sh/$1"
}

#-------------------------------------------------------------------------------

valid_integer()
{
  [ "$#" -eq 0 ] && return 1

  while [ "$#" -gt 0 ]
  do
    case "$1" in "" | *[!0123456789]*) return 2;; esac
    shift
  done
}

is_var_readonly()
{
  ( unset "$1" ) 2>/dev/null && return 1 || return 0
}

valid_shell_identifier()
{
  [ "$#" -eq 0 ] && return 1

  while [ "$#" -gt 0 ]
  do
    case "$1" in "" | [0123456789]* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_]*) return 2;; esac
    shift
  done
}

valid_cli_name()
{
  [ "$#" -eq 0 ] && return 1

  while [ "$#" -gt 0 ]
  do
    case "$1" in "" | [!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ]* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-]* | *[_-]) return 2 ;; esac
    shift
  done
}

valid_namespace_name()
{
  [ "$#" -eq 0 ] && return 1

  while [ "$#" -gt 0 ]
  do
    case "$1" in "" | [!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ]* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.]* | *[_-.]) return 2 ;; esac
    shift
  done
}

valid_dir()
{
  [ "$#" -eq 1 ] || return 1

  [ -d "$1" ] && [ ! -L "$1" ] || return 2
}

#-------------------------------------------------------------------------------

log_base_print()
{
  if [ "$#" -gt "0" ]
  then
    printf -- '%s' "$1" >&2
    shift
    if [ "$#" -gt "0" ]
    then
      printf -- ' %s' "$1" >&2
      shift
    fi
    if [ "$#" -gt "0" ]
    then
      printf -- '.%s' "$@" >&2
    fi
    printf -- '\n' >&2
  fi
}

log()
{
  log_base_print "$@"
}

fatal()
{
  EXIT_CODE="1"
  case "${1-}" in [1-9] | [1-9][0-9] | 1[0-9][0-9] | 2[0-4][0-9] | 25[0-5]) EXIT_CODE="$1"; shift;; *[!0-9]* | "") : ;; *) shift;; esac

  log fatal "$@" || log_base_print "$@"

  exit "$EXIT_CODE"
}

#-------------------------------------------------------------------------------

lang()
(
  [ "$#" -eq 2 ] || return 1
  case "$1" in "" | [!a-z0-9]* | *[!a-z0-9._-]* | *[._-]) return 1;; esac
  case "$2" in "" | [!a-z0-9]* | *[!a-z0-9._-]* | *[._-]) return 1;; esac

  lang_selected_dir=$m_LANG_CURRENT_DIR
  if [ -n "${m_CONTEXT_LOCALE-}" ]
  then
    case "$m_CONTEXT_LOCALE" in
      '' | [!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz]* | *[!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.@-]* | *[.@_-])
        lang_selected_dir=$m_LANG_FALLBACK_DIR
        ;;
      *)
        lang_context_dir="$m_LANG_DIR/$m_CONTEXT_LOCALE"
        if [ -d "$lang_context_dir" ] && [ ! -L "$lang_context_dir" ]
        then
          lang_selected_dir=$lang_context_dir
        else
          lang_selected_dir=$m_LANG_FALLBACK_DIR
        fi
        ;;
    esac
  fi

  lang_message="$(command -p -- cat "$lang_selected_dir/$1/$2" 2>/dev/null)" || \
  lang_message="$(command -p -- cat "$m_LANG_FALLBACK_DIR/$1/$2" 2>/dev/null)" || \
  lang_message="${1}.${2}"

  printf -- '%s\n' "$lang_message"
)

#-------------------------------------------------------------------------------

: "${m_LOG_LEVEL:=info}"
export -- m_LOG_LEVEL

log()
{
  (
    # Validate every operand before severity filtering so invalid calls never
    # become successful merely because their output would have been hidden.
    (
      [ "$#" -ge 3 ] || exit 1
      case "$1" in
        fatal|error|warn|info|debug|trace) :;;
        *) exit 2;;
      esac
      case "$m_LOG_LEVEL" in
        off|none|fatal|error|warn|info|debug|trace|all) :;;
        *) exit 3;;
      esac
      case "$2" in ""|[!a-z0-9]*|*[!a-z0-9._-]*|*[._-]) exit 4;; esac
      case "$3" in ""|[!a-z0-9]*|*[!a-z0-9._-]*|*[._-]) exit 5;; esac
      shift 3
      [ "$(( $# % 2 ))" -eq 0 ] || exit 6
      while [ "$#" -gt 0 ]
      do
        case "$1" in ""|[!a-z0-9]*|*[!a-z0-9._-]*|*[._-]) exit 7;; esac
        shift 2
      done
    )
    log_validation_status=$?
    [ "$log_validation_status" -eq 0 ] || exit "$log_validation_status"

    [ "$#" -ge 3 ] || exit 1

    log_severity="$1"
    shift

    case "$log_severity" in
      fatal) log_priority=1;;
      error) log_priority=2;;
      warn) log_priority=3;;
      info) log_priority=4;;
      debug) log_priority=5;;
      trace) log_priority=6;;
      *) exit 2;;
    esac

    case "$m_LOG_LEVEL" in
      off | none) log_threshold="0";;
      fatal) log_threshold="1";;
      error) log_threshold="2";;
      warn) log_threshold="3";;
      info) log_threshold="4";;
      debug) log_threshold="5";;
      trace | all) log_threshold="6";;
      *) exit 3;;
    esac

    [ "$log_priority" -le "$log_threshold" ] || exit 0

    case "$1" in "" | [!a-z0-9]* | *[!a-z0-9._-]* | *[._-]) exit 4 ;; esac
    case "$2" in "" | [!a-z0-9]* | *[!a-z0-9._-]* | *[._-]) exit 5 ;; esac

    log_domain=$1
    log_message_id=$2
    shift 2

    log_message=$(lang "$log_domain" "$log_message_id") || log_message=$log_domain.$log_message_id
    log_timestamp=$(command -p -- date '+%Y-%m-%d|%H:%M:%S' 2>/dev/null) || log_timestamp=-

    printf -- '[%s] [%s] [%s.%s] %s' \
      "$log_timestamp" \
      "$log_severity" \
      "$log_domain" \
      "$log_message_id" \
      "$log_message" >&2

    if [ ! "$(( $# % 2 ))" -eq 0 ]
    then
      printf -- '\n' >&2
      exit 6
    fi

    while [ "$#" -gt 0 ]
    do
      case "$1" in "" | [!a-z0-9]* | *[!a-z0-9._-]* | *[._-]) printf -- '\n' >&2; exit 7 ;; esac
      log_field_name=$1
      log_field_value=$2
      shift 2

      printf -- ' [%s="%s"]' \
        "$log_field_name" \
        "$log_field_value" >&2
    done

    printf -- '\n' >&2
  )

  (
    exit_code="$?"
    if [ "$exit_code" != "0" ]
    then
      printf -- '[%s] [%s] [%s] ' \
        "$(command -p -- date '+%Y-%m-%d|%H:%M:%S' 2>/dev/null)" \
        "error" \
        "log" >&2
      case "$exit_code" in
        "1") printf -- '%s ' "invalid number of arguments: $@" >&2;;
        "2") printf -- '%s ' "invalid log severity: $@" >&2;;
        "3") printf -- '%s ' "invalid m_LOG_LEVEL: $@" >&2;;
        "4") printf -- '%s ' "invalid log domain: $@" >&2;;
        "5") printf -- '%s ' "invalid message id: $@" >&2;;
        "6") printf -- '%s ' "invalid parity check of <field, value> pairs: $@" >&2;;
        "7") printf -- '%s ' "invalid field name: $@" >&2;;
        *) printf -- '%s ' "unknown error: $@" >&2;;
      esac
      printf -- '\n' >&2

      exit "$exit_code"
    fi
  )
}

#-------------------------------------------------------------------------------

# only sh and bash sets to load this file, set an env to check, (at beginning of this file) if loaded from bash init then source original bashrc
# remove aliases in any case
# remove zsh support
shell()
{
  : "${SHELL:=sh}"

  m_SHELL_NAME="${SHELL##*/}"
  export -- m_SHELL_NAME
  printf -- '%s\n' "$(tput setaf 2)$(tput bold)${m_SHELL_NAME}$(tput sgr0)" >&2

  # custom extra shell bootstrap file
  : "${m_SHELL_EXT:=}"
  export m_SHELL_EXT

  case "$m_SHELL_NAME" in
    bash)
      export m_LOAD_MODE="shell"

      exec "$SHELL" --rcfile "$m_BOOTSTRAP_BIN" "$@"
    ;;

    sh | dash | ash)
      export m_LOAD_MODE="shell"

      m_SHELL_ENV="${ENV-}"
      export -- m_SHELL_ENV

      ENV="$m_BOOTSTRAP_BIN"
      export -- ENV

      # unset shell_conf_dir
      exec "$SHELL" "$@"
    ;;

    *)
      # log that there is no support for m functions
      exec "$SHELL" "$@"
    ;;
  esac
}

#-------------------------------------------------------------------------------

# quote [arg] ...
# returns a perfectly safe quoted string.
# typical use is to store/restore command arguments:
# current_args="$(quote "$@")"
# set -- foo bar baz boo
# eval "set -- $current_args"
quote()
(
  while [ "$#" -gt 0 ]
  do
    _quote_arg="$1"

    printf "'" || exit 1

    while [ "$_quote_arg" != "${_quote_arg#*"'"}" ]
    do
      _quote_part="${_quote_arg%%"'"*}"

      printf "%s'\\\\''" "$_quote_part" || exit 2

      _quote_arg="${_quote_arg#*"'"}"
    done

    printf "%s'" "$_quote_arg" || exit 3

    shift

    if [ "$#" -gt 0 ]
    then
      printf " " || exit 4
    fi
  done
)

#-------------------------------------------------------------------------------

pathsearch()
{
  [ "$#" -eq 2 ] && [ -n "$1" ] && [ -n "$2" ] && [ "$1" != "PATH" ] || return 1

  case "$1" in "" | [0-9]* | *[!a-zA-Z0-9_]*) return 2 ;; esac

  eval $1=''

  if [ "${2#*/}" != "$2" ]
  then
    [ -f "$2" ] || return 3
  else
    [ -n "${PATH-}" ] || return 4

    set -- "$1" "$(
      set -eu
      shift

      pathsearch_path="$PATH:"

      while [ -n "$pathsearch_path" ]
      do
        pathsearch_dir=${pathsearch_path%%:*}
        pathsearch_path=${pathsearch_path#*:}

        [ -n "$pathsearch_dir" ] || pathsearch_dir=.

        pathsearch_candidate="$pathsearch_dir/$1"

        if [ -f "$pathsearch_candidate" ]
        then
          printf -- '%s' "${pathsearch_candidate}x"
          exit 0
        fi
      done

      exit 1
    )"

    set -- "$1" "${2%x}"
    [ -n "$2" ] || return 5
  fi

  readpathce "$1" "$2" || return 6
}

#-------------------------------------------------------------------------------

exist_function()
(
  [ "$#" -eq "1" ] || return 1
  case "$1" in "" | [0-9]* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_]*) return 2;; esac

  unalias "$1" 2>/dev/null || :

  _exist_function_command="$(command -v "$1" 2>/dev/null)" || return 6
  case "$_exist_function_command" in */*) return 7 ;; esac

  unset -f "$1" 2>/dev/null || return 8
  _exist_function_reserved_word="$(command -v "$1" 2>/dev/null)" && return 9
  [ "$_exist_function_command" = "$_exist_function_reserved_word" ] && return 10

  return 0
)

#-------------------------------------------------------------------------------

exec_if_exist_function()
{
  exist_function "$1" && "$@"
}

#-------------------------------------------------------------------------------

waituser()
{
  # detect if launched from gui or active terminal
  PARENT_PROCESS="$(ps -o 'cmd=' -p $(ps -o 'ppid=' -p $$))"
  #if [ "$PARENT_PROCESS" != "bash" ]
  if [ "${PARENT_PROCESS%sh}" = "$PARENT_PROCESS" ]
  then
    echo ""
    echo "--------------------------------------------------------------------------------"
    echo "press ENTER to exit"
    read -r EXIT_VAR
  fi
}

#-------------------------------------------------------------------------------
# ROOT RESOLUTION
#-------------------------------------------------------------------------------

# readpathce "m_BOOTSTRAP_BIN" "$0" && [ -f "$m_BOOTSTRAP_BIN" ] || { printf -- '%s\n' 'bootstrap bin resolution error' >&2; exit 1; }
#
# m_ROOT=${m_BOOTSTRAP_BIN%/*}
# [ -n "$m_ROOT" ] || m_ROOT=/
#
# (cd -- "$m_ROOT" 2>/dev/null) || { printf -- '%s\n' 'bootstrap dir error' >&2; exit 1; }
#
# export_readonly m_BOOTSTRAP_BIN m_ROOT

#-------------------------------------------------------------------------------
# SYSTEM VARIABLES
#-------------------------------------------------------------------------------

export_readonly m_BOOTSTRAP_BIN m_ROOT && \
export_readonly m_SYS_DIR="$m_ROOT/sys" && \
export_readonly m_SYS_ENV_FILE="$m_SYS_DIR/env" && \
export_readonly m_SYS_BIN_DIR="$m_SYS_DIR/bin" && \
export_readonly m_SYS_LIB_DIR="$m_SYS_DIR/lib" && \
export_readonly m_SYS_LANG_DIR="$m_SYS_DIR/lang" && \
export_readonly m_LANG_FALLBACK="en_US" && \
export_readonly m_TEXT_ENCODING="UTF-8" || \
{ printf -- '%s\n' 'export_readonly error' >&2; return 1 2>/dev/null || exit 1; }


# export_readonly m_BIN_DIR="$m_ROOT/bin"
# export_readonly m_BIN_SYS_DIR="$m_BIN_DIR/sys"
# export_readonly m_BIN_SYS_OSARCH_DIR="$m_BIN_DIR/sys-osarch"
# export_readonly m_BIN_EXT_DIR="$m_BIN_DIR/ext"
# export_readonly m_BIN_EXT_OSARCH_DIR="$m_BIN_DIR/ext-osarch"
# export_readonly m_LIB_DIR="$m_ROOT/lib"
# export_readonly m_PKG_DIR="$m_ROOT/pkg"
# export_readonly m_RES_DIR="$m_ROOT/res"
# export_readonly m_LANG_DIR="$m_RES_DIR/sys/lang"
# export_readonly m_SRC_DIR="$m_ROOT/src"
#
# export_readonly PAGER="pager"
#
# export_readonly m_LANGUAGE_FALLBACK="en_US"
# export_readonly m_TEXT_ENCODING="UTF-8"
# export_readonly m_LANG_CURRENT_DIR="$m_LANG_DIR/current"
# export_readonly m_LANG_FALLBACK_DIR="$m_LANG_DIR/$m_LANGUAGE_FALLBACK"
#
# export_readonly m_STATE_DIR="$m_ROOT/state"
# m_STATE_SYS_DIR="$m_STATE_DIR/system/current"
# export m_STATE_SYS_DIR
# m_STATE_USER_DIR="$m_STATE_DIR/user/default"
# export m_STATE_USER_DIR
# m_CONTEXT_USER_IDENTITY=default
# m_CONTEXT_LOCALE=
# export m_CONTEXT_USER_IDENTITY m_CONTEXT_LOCALE
#
# export -- m_LOG_LEVEL

#-------------------------------------------------------------------------------
# LOAD CORE LIB
#-------------------------------------------------------------------------------

# . "$m_LIB_DIR/sys/sh/core.lib.sh"
#
# if [ "${m_CONTEXT_ENVELOPE+x}" = x ]
# then
#   _context_envelope_validate || fatal execution context-envelope-invalid operation context
#   m_CONTEXT_ENVELOPE_VALIDATED=1
#   export m_CONTEXT_ENVELOPE_VALIDATED
# else
#   context || fatal execution context-defaults-initialization-failed operation context
#   m_CONTEXT_ENVELOPE_VALIDATED=1
#   export m_CONTEXT_ENVELOPE_VALIDATED
# fi

#-------------------------------------------------------------------------------
# GLOBAL EXECUTION ENVIRONMENT
#-------------------------------------------------------------------------------

# if [ -f "$m_STATE_SYS_DIR/sys/environment/cache/env" ]
# then
#   . "$m_STATE_SYS_DIR/sys/environment/cache/env" || fatal execution execution-failed operation global-environment
# fi
#
# if [ -f "$m_STATE_SYS_DIR/sys/environment/cache/env-osarch" ]
# then
#   . "$m_STATE_SYS_DIR/sys/environment/cache/env-osarch" || fatal execution execution-failed operation global-environment
# fi
#
# PATH=$m_BIN_SYS_OSARCH_DIR:$m_BIN_SYS_DIR:$m_BIN_EXT_OSARCH_DIR:$m_BIN_EXT_DIR${PATH:+:$PATH}
# export -- PATH

if [ -f "$m_SYS_ENV_FILE" ]
then
  . "$m_SYS_ENV_FILE" || { log fatal execution execution-failed operation global-environment || :; return 1 2>/dev/null || exit 1; }
fi

PATH="${m_SYS_BIN_DIR}:${m_SYS_LIB_DIR}${PATH:+:$PATH}"
export -- PATH

_m_runtime_ready()
{
  [ "$1" = "$m_BOOTSTRAP_BIN" ]
}

#-------------------------------------------------------------------------------
# EXECUTE
#-------------------------------------------------------------------------------

# unset m_COMMAND_BIN

# if [ "$#" -eq 0 ]
# then
#   shell
#   exit "$?"
# fi

# # prevent loop, but not immune to hard links...maybe it's better to remove it!!!
# if m_COMMAND_RESOLVED="$(command -v -- "$1" 2>/dev/null)" && [ "${m_COMMAND_RESOLVED#*/}" != "$m_COMMAND_RESOLVED" ] && readpathce "m_COMMAND_RESOLVED" "$m_COMMAND_RESOLVED"
# then
#   [ "$m_COMMAND_RESOLVED" != "$m_BOOTSTRAP_BIN" ] || fatal filesystem path-invalid command-original "$1" command-resolved "$m_COMMAND_RESOLVED"
# fi
# unset m_COMMAND_RESOLVED

# exec "$@"



case "$m_LOAD_MODE" in
  lib)
    unset m_LOAD_MODE

    return 0
  ;;

  exec)
    unset m_LOAD_MODE

    if [ "$#" -eq 0 ]
    then
      shell
      exit "$?"
    fi

    exec "$@"
  ;;

  shell)
    unset m_LOAD_MODE

    case "$m_SHELL_NAME" in
      bash)
        if [ -r "$HOME/.bashrc" ]
        then
          . "$HOME/.bashrc"
        fi

        \builtin shopt -u expand_aliases

        PS1="\[$(tput setaf 7)$(tput bold)\]${m_SHELL_NAME}\[$(tput sgr0)$(tput setaf 2)\] \u\[$(tput setaf 7)\]@\[$(tput setaf 2)\]\h\[$(tput setaf 7)\]:\[$(tput setaf 2)\]\w\[$(tput setaf 4)\] \\\$\[$(tput sgr0)\] "
      ;;

      sh | dash | ash)
        ENV=${m_SHELL_ENV-}
        unset m_SHELL_ENV

        if [ -n "$ENV" ] && [ -r "$ENV" ]
        then
          . "$ENV"
        fi

        \unalias -a

        PS1="${m_SHELL_NAME} $(uname -n):\${PWD}\$ "
      ;;
    esac

    if [ -n "$m_SHELL_EXT" ] && [ -f "$m_SHELL_EXT" ] && [ -r "$m_SHELL_EXT" ]
    then
      . "$m_SHELL_EXT"
    fi
  ;;
esac
