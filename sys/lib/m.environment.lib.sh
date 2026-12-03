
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

# loadsyslib()
# {
#   [ "$#" -eq 1 ] || return 1
#
#   loadlib "sys/sh/$1"
# }

loadsyslib()
{
  [ "$#" -eq 1 ] || return 1

  set -- "$m_SYS_LIB_DIR/${1}.lib.sh"
  [ -f "$1" ] && [ -r "$1" ] || return 2

  . "$1"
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

shell()
{
  : "${SHELL:=sh}"

  m_SHELL_NAME="${SHELL##*/}"
  export -- m_SHELL_NAME
  printf -- '%s\n' "$(tput setaf 2)$(tput bold)${m_SHELL_NAME}$(tput sgr0)" >&2

  shell_conf_dir="$(command -- state-path system sys shell conf)" || return 1

  : "${m_SHELL_EXT:=}"
  export m_SHELL_EXT

  case "${SHELL##*/}" in
    bash)
      exec "$SHELL" --rcfile "$shell_conf_dir/bash/bashrc" "$@"
      ;;

    zsh)
      unset m_SHELL_ZDOTDIR

      if [ "${ZDOTDIR+x}" = "x" ]
      then
        m_SHELL_ZDOTDIR="$ZDOTDIR"
        export -- m_SHELL_ZDOTDIR
      fi

      shell_home_dir="$(command -- state-path user sys shell home)" || return 1
      shell_zdotdir_init="$shell_home_dir/zsh"
      command -p -- mkdir -p "$shell_zdotdir_init" || return 1

      for shell_zdotfile in .zshenv .zprofile .zshrc
      do
        shell_zdottmp="$shell_zdotdir_init/$shell_zdotfile.$$"

        if ! printf -- '. "$(state-path system sys shell conf)/zsh/%s"\n' "$shell_zdotfile" > "$shell_zdottmp"
        then
          command -p -- rm -f "$shell_zdottmp" 2>/dev/null
          return 1
        fi

        if ! command -p -- mv -f "$shell_zdottmp" "$shell_zdotdir_init/$shell_zdotfile"
        then
          command -p -- rm -f "$shell_zdottmp" 2>/dev/null
          return 1
        fi
      done

      m_SHELL_ZDOTDIR_INIT="$shell_zdotdir_init"
      export -- m_SHELL_ZDOTDIR_INIT

      ZDOTDIR="$m_SHELL_ZDOTDIR_INIT"
      export -- ZDOTDIR

      unset shell_conf_dir shell_home_dir shell_zdotdir_init shell_zdotfile shell_zdottmp

      exec "$SHELL" "$@"
      ;;

    sh | dash | ash)
      m_SHELL_ENV="${ENV-}"
      export -- m_SHELL_ENV

      ENV="$shell_conf_dir/sh/env"
      export -- ENV

      unset shell_conf_dir
      exec "$SHELL" "$@"
      ;;

    *)
      unset shell_conf_dir
      exec "$SHELL" "$@"
      ;;
  esac
}

#-------------------------------------------------------------------------------
# SYSTEM VARIABLES
#-------------------------------------------------------------------------------

export_readonly m_BOOTSTRAP_BIN m_ROOT && \
export_readonly m_SYS_DIR="$m_ROOT/sys" && \
export_readonly m_SYS_BIN_DIR="$m_SYS_DIR/bin" && \
export_readonly m_SYS_LIB_DIR="$m_SYS_DIR/lib" && \
export_readonly m_SYS_CORE_LIB="$m_SYS_LIB_DIR/core.lib.sh" && \
export_readonly m_RUNTIME_LIB="$m_SYS_LIB_DIR/runtime-loader.lib.sh" && \
export_readonly m_SYS_LANG_DIR="$m_SYS_DIR/lang" && \
export_readonly m_LANG_FALLBACK="en_US" && \
export_readonly m_TEXT_ENCODING="UTF-8" || \
{ printf -- '%s\n' 'export_readonly error' >&2; unset _m_load_mode; return 1 2>/dev/null || exit 1; }

#-------------------------------------------------------------------------------
# GLOBAL EXECUTION ENVIRONMENT
#-------------------------------------------------------------------------------

if [ -f "$m_SYS_CORE_LIB" ] && [ "${m_SYS_CORE_LIB_LOADED-}" != "$m_SYS_CORE_LIB" ]
then
  . "$m_SYS_CORE_LIB" || { log fatal execution execution-failed operation global-environment || :; unset _m_load_mode; return 1 2>/dev/null || exit 1; }
  export -- m_SYS_CORE_LIB_LOADED="$m_SYS_CORE_LIB"
fi

# PATH="${m_SYS_BIN_DIR}:${m_SYS_LIB_DIR}${PATH:+:$PATH}"
# export -- PATH

case "${PATH-}" in
  "$m_SYS_BIN_DIR:$m_SYS_LIB_DIR" | "$m_SYS_BIN_DIR:$m_SYS_LIB_DIR:"*) : ;;
  *) PATH="${m_SYS_BIN_DIR}:${m_SYS_LIB_DIR}${PATH:+:$PATH}" ;;
esac
export -- PATH

m_runtime_ready()
{
  case "$#" in
    0) return 0;;
    1) [ "$1" = "$m_BOOTSTRAP_BIN" ];;
    *) return 2;;
  esac
}
