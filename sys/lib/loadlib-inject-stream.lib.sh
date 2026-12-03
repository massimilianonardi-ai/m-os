# Explicit POSIX shell source injection, adapted from m-core.
# Generate on the sender; execute only in a fresh receiving shell.
loadlib_inject_stream()
(
  _lis_fail()
  {
    printf 'loadlib_inject_stream: %s\n' "$2" >&2
    exit "$1"
  }

  # Keep the original explicit reference/command grammar and quoted argv.
  _lis_refs= _lis_paths= _lis_names= _lis_commands= _lis_one= _lis_args=
  _lis_runtime="${m_SYS_LIB_DIR:?m: system library directory not initialized}/m.runtime.lib.sh"
  [ -f "$_lis_runtime" ] && [ -r "$_lis_runtime" ] || _lis_fail 2 "unreadable source"

  while [ "$#" -gt 0 ] && [ "$1" != -- ]
  do
    case "$1" in
      --command)
        [ "$#" -ge 3 ] || _lis_fail 1 "invalid invocation"
        _lis_name=$2 _lis_path=$3
        shift 3
        valid_shell_identifier "$_lis_name" || _lis_fail 1 "invalid invocation"
        case "$_lis_name" in
          case|do|done|elif|else|esac|fi|for|function|if|in|select|then|time|until|while|namespace|coproc|\
          break|continue|eval|exec|exit|export|readonly|return|set|shift|times|trap|unset|\
          alias|bg|cd|command|false|fc|fg|getopts|hash|jobs|kill|newgrp|pwd|read|true|type|ulimit|umask|unalias|wait|\
          printf|echo|test|local|builtin|enable|declare|typeset|source|cat|sh|loadlib|loadsyslib|m_runtime_ready|loadlib_inject_stream|_lis_*|\
          readpathce|export_readonly|valid_integer|valid_shell_identifier|valid_cli_name|valid_namespace_name|valid_dir|is_var_readonly|\
          log_base_print|log|fatal|lang|quote|pathsearch|exist_function|exec_if_exist_function|waituser) _lis_fail 1 "invalid or duplicate reference/name";;
        esac
        case " $_lis_names " in *" $_lis_name "*) _lis_fail 1 "invalid or duplicate reference/name";; esac
        [ -f "$_lis_path" ] && [ -r "$_lis_path" ] || _lis_fail 2 "unreadable source"
        _lis_names="$_lis_names $_lis_name"
        _lis_quoted=$(quote "$_lis_name" "$_lis_path") || _lis_fail 3 "generation failed"
        _lis_commands="$_lis_commands $_lis_quoted"
        continue;;
      --library)
        [ "$#" -ge 3 ] || _lis_fail 1 "invalid invocation"
        _lis_ref=$2 _lis_path=$3
        shift 3;;
      -*) _lis_fail 1 "invalid or duplicate reference/name";;
      *) _lis_ref=$1; _lis_path="$m_SYS_LIB_DIR/$1.lib.sh"; shift;;
    esac
    # Relative logical reference, no empty or traversal components.
    case "$_lis_ref" in
      ''|/*|*/|*//*|*[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-]*) _lis_fail 1 "invalid or duplicate reference/name";;
    esac
    case "/$_lis_ref/" in */./*|*/../*|*/-*) _lis_fail 1 "invalid or duplicate reference/name";; esac
    case " $_lis_refs " in *" $_lis_ref "*) _lis_fail 1 "invalid or duplicate reference/name";; esac
    [ -f "$_lis_path" ] && [ -r "$_lis_path" ] || _lis_fail 2 "unreadable source"
    _lis_refs="$_lis_refs $_lis_ref"
    _lis_quoted=$(quote "$_lis_path") || _lis_fail 3 "generation failed"
    _lis_paths="$_lis_paths $_lis_quoted"
  done

  if [ "$#" -gt 0 ]
  then
    shift
    [ "$#" -gt 0 ] || _lis_fail 1 "invalid invocation"
    _lis_one=$1; shift
    [ -f "$_lis_one" ] && [ -r "$_lis_one" ] || _lis_fail 2 "unreadable source"
    _lis_args=$(quote "$@") || _lis_fail 3 "generation failed"
  fi

  # Stage and syntax-check on the sender before writing any stdout.
  _lis_tmp=$(command -p mktemp -d "${TMPDIR:-/tmp}/m-stream.XXXXXXXX") || _lis_fail 3 "generation failed"
  trap 'command -p rm -rf -- "$_lis_tmp"' 0
  trap 'exit 3' HUP INT TERM

  _lis_emit()
  {
    # Fresh interpreter: never inherit the sender's physical runtime binding.
    command -p cat <<'STREAM' || return 3
set +a
unset m_RUNTIME_LIB m_BOOTSTRAP_BIN m_ROOT m_LIB_DIR m_SYS_DIR m_SYS_LIB_DIR \
  m_SYS_LANG_DIR m_LANG_DIR m_LANG_CURRENT_DIR m_LANG_FALLBACK_DIR m_CONTEXT_LOCALE || exit 2
STREAM
    command -p cat < "$_lis_runtime" || return 3
    command -p cat <<'STREAM' || return 3

m_RUNTIME_LIB=/dev/null
readonly m_RUNTIME_LIB
m_runtime_ready()
{
  case "$#" in 0) return 0;; 1) return 1;; *) return 2;; esac
}
STREAM
    eval "set -- $_lis_paths" || return 3
    _lis_i=0
    for _lis_path
    do
      _lis_i=$((_lis_i + 1))
      printf '\n_lis_library_%s()\n{\n  :\n' "$_lis_i" || return 3
      command -p cat < "$_lis_path" || return 3
      printf '\n}\n' || return 3
    done
    command -p cat <<'STREAM' || return 3

loadsyslib()
{
  [ "$#" -eq 1 ] || return 1
  case "$1" in
STREAM
    _lis_i=0
    # References have already been restricted to non-whitespace literal names.
    set -f
    IFS=' '
    for _lis_ref in $_lis_refs
    do
      _lis_i=$((_lis_i + 1))
      _lis_quoted=$(quote "$_lis_ref") || return 3
      printf '    %s) _lis_library_%s ;;\n' "$_lis_quoted" "$_lis_i" || return 3
    done
    command -p cat <<'STREAM' || return 3
    *) return 2;;
  esac
}
loadlib()
{
  [ "$#" -eq 1 ] || return 1
  case "$1" in sys/sh/*) loadsyslib "${1#sys/sh/}";; *) return 2;; esac
}
STREAM
    for _lis_ref in $_lis_refs
    do
      _lis_quoted=$(quote "$_lis_ref") || return 3
      printf 'loadsyslib %s || exit "$?"\n' "$_lis_quoted" || return 3
    done
    eval "set -- $_lis_commands" || return 3
    while [ "$#" -gt 0 ]
    do
      printf '\n%s()\n(\n  :\n' "$1" || return 3
      command -p cat < "$2" || return 3
      printf '\n)\n' || return 3
      shift 2
    done
    if [ -n "$_lis_one" ]
    then
      printf '\n_lis_command()\n(\n  :\n' || return 3
      command -p cat < "$_lis_one" || return 3
      printf '\n)\n_lis_command%s\n' "${_lis_args:+ $_lis_args}" || return 3
    fi
    if [ ! -t 0 ]
    then
      printf '\n' || return 3
      command -p cat || return 3
    fi
  }
  _lis_emit > "$_lis_tmp/stream" || _lis_fail 3 "generation failed"
  command -p sh -n "$_lis_tmp/stream" || _lis_fail 3 "invalid generated shell syntax"
  command -p cat < "$_lis_tmp/stream" || _lis_fail 3 "generation failed"
)
