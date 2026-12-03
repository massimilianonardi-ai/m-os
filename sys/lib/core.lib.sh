

export_readonly m_BIN_DIR="$m_ROOT/bin"
export_readonly m_BIN_SYS_DIR="$m_BIN_DIR/sys"
export_readonly m_BIN_SYS_OSARCH_DIR="$m_BIN_DIR/sys-osarch"
export_readonly m_BIN_EXT_DIR="$m_BIN_DIR/ext"
export_readonly m_BIN_EXT_OSARCH_DIR="$m_BIN_DIR/ext-osarch"
export_readonly m_LIB_DIR="$m_ROOT/lib"
export_readonly m_PKG_DIR="$m_ROOT/pkg"
export_readonly m_RES_DIR="$m_ROOT/res"
export_readonly m_LANG_DIR="$m_RES_DIR/sys/lang"
export_readonly m_SRC_DIR="$m_ROOT/src"

export_readonly PAGER="pager"

export_readonly m_LANGUAGE_FALLBACK="en_US"
export_readonly m_TEXT_ENCODING="UTF-8"
export_readonly m_LANG_CURRENT_DIR="$m_LANG_DIR/current"
export_readonly m_LANG_FALLBACK_DIR="$m_LANG_DIR/$m_LANGUAGE_FALLBACK"

export_readonly m_STATE_DIR="$m_ROOT/state"
m_STATE_SYS_DIR="$m_STATE_DIR/system/current"
export m_STATE_SYS_DIR
m_STATE_USER_DIR="$m_STATE_DIR/user/default"
export m_STATE_USER_DIR
m_CONTEXT_USER_IDENTITY=default
m_CONTEXT_LOCALE=
export m_CONTEXT_USER_IDENTITY m_CONTEXT_LOCALE


if [ "${m_CONTEXT_ENVELOPE+x}" = x ]
then
  _context_envelope_validate || fatal execution context-envelope-invalid operation context
  m_CONTEXT_ENVELOPE_VALIDATED=1
  export m_CONTEXT_ENVELOPE_VALIDATED
else
  context || fatal execution context-defaults-initialization-failed operation context
  m_CONTEXT_ENVELOPE_VALIDATED=1
  export m_CONTEXT_ENVELOPE_VALIDATED
fi

if [ -f "$m_STATE_SYS_DIR/sys/environment/cache/env" ]
then
  . "$m_STATE_SYS_DIR/sys/environment/cache/env" || fatal execution execution-failed operation global-environment
fi

if [ -f "$m_STATE_SYS_DIR/sys/environment/cache/env-osarch" ]
then
  . "$m_STATE_SYS_DIR/sys/environment/cache/env-osarch" || fatal execution execution-failed operation global-environment
fi
