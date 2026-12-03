# Generator for explicit in-memory system-library and command injection streams.
#
# Public function:
#   loadlib_inject_stream
#     [LIBRARY_REFERENCE | --library LIBRARY_REFERENCE LOCAL_SOURCE |
#      --command COMMAND_NAME LOCAL_SOURCE]...
#     [-- COMMAND_SOURCE [COMMAND_ARG...]]
#
# The caller supplies the complete embedded library set and named command-source
# set explicitly. No dependency parsing or transitive-closure discovery is
# performed. Non-TTY standard input, when present, is appended as shell source
# after the selected libraries, named commands and optional one-shot command.
# The m runtime is emitted first; output is progressive, never staged.

loadlib_inject_stream()
(
  _loadlib_inject_stream_refs=
  _loadlib_inject_stream_paths=
  _loadlib_inject_stream_count=0
  _loadlib_inject_stream_commands=
  _loadlib_inject_stream_command_names=
  _loadlib_inject_stream_command=
  _loadlib_inject_stream_args=
  _loadlib_inject_stream_has_command=0

  _loadlib_inject_stream_runtime="${m_SYS_LIB_DIR:?m: system library directory not initialized}/m.runtime.lib.sh"
  [ -f "$_loadlib_inject_stream_runtime" ] &&
    [ -r "$_loadlib_inject_stream_runtime" ] ||
    return 2

  while [ "$#" -gt 0 ] && [ "$1" != "--" ]
  do
    if [ "$1" = "--command" ]
    then
      shift
      [ "$#" -ge 2 ] || return 1

      _loadlib_inject_stream_name=$1
      _loadlib_inject_stream_path=$2
      shift 2

      case "$_loadlib_inject_stream_name" in
        "" | [!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_]* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_]*)
          return 1
          ;;
        case | do | done | elif | else | esac | fi | for | function | if | in | namespace | select | then | time | until | while | coproc)
          return 1
          ;;
        break | continue | eval | exec | exit | export | readonly | return | set | shift | times | trap | unset)
          return 1
          ;;
        alias | bg | cd | command | false | fc | fg | getopts | hash | jobs | kill | newgrp | pwd | read | true | type | ulimit | umask | unalias | wait | printf | echo | test | local | builtin | enable | declare | typeset | source | cat | sh)
          return 1
          ;;
        loadlib | loadsyslib | loadlib_inject_stream | m_runtime_ready | _loadlib_inject_stream_* | readpathce | export_readonly | valid_integer | valid_shell_identifier | valid_cli_name | valid_namespace_name | valid_dir | is_var_readonly | log_base_print | log | fatal | lang | quote | pathsearch | exist_function | exec_if_exist_function | waituser)
          return 1
          ;;
      esac

      case " $_loadlib_inject_stream_command_names " in
        *" $_loadlib_inject_stream_name "*) return 1 ;;
      esac

      [ -f "$_loadlib_inject_stream_path" ] &&
        [ -r "$_loadlib_inject_stream_path" ] ||
        return 2

      _loadlib_inject_stream_quoted_path="$(quote "$_loadlib_inject_stream_path")" || return 3
      if [ -n "$_loadlib_inject_stream_commands" ]
      then
        _loadlib_inject_stream_commands="$_loadlib_inject_stream_commands $_loadlib_inject_stream_name $_loadlib_inject_stream_quoted_path"
      else
        _loadlib_inject_stream_commands="$_loadlib_inject_stream_name $_loadlib_inject_stream_quoted_path"
      fi

      if [ -n "$_loadlib_inject_stream_command_names" ]
      then
        _loadlib_inject_stream_command_names="$_loadlib_inject_stream_command_names $_loadlib_inject_stream_name"
      else
        _loadlib_inject_stream_command_names=$_loadlib_inject_stream_name
      fi

      continue
    fi

    if [ "$1" = "--library" ]
    then
      shift
      [ "$#" -ge 2 ] || return 1
      _loadlib_inject_stream_ref=$1
      _loadlib_inject_stream_path=$2
      shift 2
    else
      case "$1" in -*) return 1 ;; esac
      _loadlib_inject_stream_ref=$1
      _loadlib_inject_stream_path="$m_SYS_LIB_DIR/${1}.lib.sh"
      shift
    fi

    case "$_loadlib_inject_stream_ref" in
      "" | /* | */ | *//* | *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-]*) return 1 ;;
    esac
    case "/$_loadlib_inject_stream_ref/" in */./* | */../* | */-*) return 1 ;; esac

    _loadlib_inject_stream_quoted_ref="$(quote "$_loadlib_inject_stream_ref")" || return 3
    case " $_loadlib_inject_stream_refs " in
      *" $_loadlib_inject_stream_quoted_ref "*) return 1 ;;
    esac
    [ -f "$_loadlib_inject_stream_path" ] &&
      [ -r "$_loadlib_inject_stream_path" ] ||
      return 2

    _loadlib_inject_stream_quoted_path="$(quote "$_loadlib_inject_stream_path")" || return 3
    if [ -n "$_loadlib_inject_stream_refs" ]
    then
      _loadlib_inject_stream_refs="$_loadlib_inject_stream_refs $_loadlib_inject_stream_quoted_ref"
      _loadlib_inject_stream_paths="$_loadlib_inject_stream_paths $_loadlib_inject_stream_quoted_path"
    else
      _loadlib_inject_stream_refs=$_loadlib_inject_stream_quoted_ref
      _loadlib_inject_stream_paths=$_loadlib_inject_stream_quoted_path
    fi

    _loadlib_inject_stream_count=$((_loadlib_inject_stream_count + 1))
  done

  if [ "$#" -gt 0 ]
  then
    shift

    [ "$#" -gt 0 ] || return 1

    _loadlib_inject_stream_command=$1
    shift

    [ -f "$_loadlib_inject_stream_command" ] &&
      [ -r "$_loadlib_inject_stream_command" ] ||
      return 2

    _loadlib_inject_stream_args="$(quote "$@")" || return 3
    _loadlib_inject_stream_has_command=1
  fi

  # Start emitting only after the argument and source-path preflight.
  cat <<'STREAM' || exit 3
set +a
unset m_RUNTIME_LIB m_BOOTSTRAP_BIN m_ROOT m_LIB_DIR m_SYS_DIR m_SYS_LIB_DIR \
  m_SYS_LANG_DIR m_LANG_DIR m_LANG_CURRENT_DIR m_LANG_FALLBACK_DIR m_CONTEXT_LOCALE || exit 2
STREAM
  cat < "$_loadlib_inject_stream_runtime" || exit 3
  cat <<'STREAM' || exit 3

m_RUNTIME_LIB=/dev/null
readonly m_RUNTIME_LIB
m_runtime_ready()
{
  case "$#" in 0) return 0;; 1) return 1;; *) return 2;; esac
}
STREAM

  eval "set -- $_loadlib_inject_stream_paths"

  _loadlib_inject_stream_index=0
  for _loadlib_inject_stream_path
  do
    _loadlib_inject_stream_index=$((_loadlib_inject_stream_index + 1))

    printf '\n_loadlib_inject_stream_library_%s()\n{\n  :\n' "$_loadlib_inject_stream_index" || exit 3
    cat < "$_loadlib_inject_stream_path" || exit 3
    printf '\n}\n' || exit 3
  done

  printf '\nloadsyslib()\n{\n' || exit 3
  printf '  [ "$#" -eq 1 ] || return 1\n' || exit 3
  printf '  case "$1" in\n' || exit 3

  eval "set -- $_loadlib_inject_stream_refs"
  _loadlib_inject_stream_index=0
  for _loadlib_inject_stream_ref
  do
    _loadlib_inject_stream_index=$((_loadlib_inject_stream_index + 1))
    _loadlib_inject_stream_case="$(quote "$_loadlib_inject_stream_ref")" || exit 3
    printf '    %s) _loadlib_inject_stream_library_%s ;;\n' \
      "$_loadlib_inject_stream_case" \
      "$_loadlib_inject_stream_index" ||
      exit 3
  done

  printf '    *) return 2 ;;\n' || exit 3
  printf '  esac\n' || exit 3
  printf '}\n' || exit 3
  cat <<'STREAM' || exit 3

loadlib()
{
  [ "$#" -eq 1 ] || return 1
  case "$1" in sys/sh/*) loadsyslib "${1#sys/sh/}";; *) return 2;; esac
}
STREAM

  if [ "$_loadlib_inject_stream_count" -gt 0 ]
  then
    printf '\n' || exit 3
    for _loadlib_inject_stream_ref
    do
      _loadlib_inject_stream_case="$(quote "$_loadlib_inject_stream_ref")" || exit 3
      printf 'loadsyslib %s || exit "$?"\n' "$_loadlib_inject_stream_case" || exit 3
    done
  fi

  if [ -n "$_loadlib_inject_stream_commands" ]
  then
    eval "set -- $_loadlib_inject_stream_commands"

    while [ "$#" -gt 0 ]
    do
      _loadlib_inject_stream_name=$1
      _loadlib_inject_stream_path=$2
      shift 2

      printf '\n%s()\n(\n  :\n' "$_loadlib_inject_stream_name" || exit 3
      cat < "$_loadlib_inject_stream_path" || exit 3
      printf '\n)\n' || exit 3
    done
  fi

  if [ "$_loadlib_inject_stream_has_command" -eq 1 ]
  then
    printf '\n_loadlib_inject_stream_command()\n(\n  :\n' || exit 3
    cat < "$_loadlib_inject_stream_command" || exit 3
    printf '\n)\n' || exit 3

    if [ -n "$_loadlib_inject_stream_args" ]
    then
      printf '\n_loadlib_inject_stream_command %s\n' "$_loadlib_inject_stream_args" || exit 3
    else
      printf '\n_loadlib_inject_stream_command\n' || exit 3
    fi
  fi

  if [ ! -t 0 ]
  then
    printf '\n' || exit 3
    cat || exit 3
  fi
)
