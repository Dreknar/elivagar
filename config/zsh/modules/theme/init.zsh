# Colors of the active variant for this shell, and the `elivagar` command that switches them.

_elivagar_load_theme() {
  local -r theme=$ELIVAGAR_STATE/theme
  [[ -r $theme/shell.zsh ]] || return 0
  source $theme/shell.zsh
  zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
  export FZF_DEFAULT_OPTS="--height=60% --layout=reverse --border=rounded --info=inline-right --prompt='❯ ' --pointer='❯' --marker='•' $ELIVAGAR_FZF_COLORS"
  export EZA_CONFIG_DIR=$theme/eza
  export LG_CONFIG_FILE=$XDG_CONFIG_HOME/lazygit/config.yml,$theme/lazygit.yml
  export RIPGREP_CONFIG_PATH=$theme/ripgreprc
  export TLRC_CONFIG=$theme/tlrc.toml
  export GLAMOUR_STYLE=$theme/glow.json
}

# The command itself changes files; the wrapper then refreshes the running shell.
elivagar() {
  command elivagar "$@" || return
  case ${1:-} in
    dark | light | auto)
      _elivagar_load_theme
      _elivagar_load_prompt
      ;;
    python) _elivagar_load_python ;;
  esac
}

# In auto mode a new shell follows the system appearance.
if [[ -r $ELIVAGAR_STATE/variant && $(<$ELIVAGAR_STATE/variant) == auto ]]; then
  command elivagar auto --quiet
fi
_elivagar_load_theme

# These take their colors only from an option or a directory.
glow() { command glow --style $ELIVAGAR_STATE/theme/glow.json "$@"; }
jnv() { command jnv --config $ELIVAGAR_STATE/theme/jnv.toml "$@"; }
lazydocker() { CONFIG_DIR=$ELIVAGAR_STATE/theme/lazydocker command lazydocker "$@"; }
