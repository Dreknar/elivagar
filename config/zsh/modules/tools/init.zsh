# Tools that hook into the shell. The generated code is cached until the tool is updated.

_elivagar_source_cached() {
  local -r name=$1 tool=$2
  local -r cache=$XDG_CACHE_HOME/elivagar/$name.zsh
  (( ${+commands[$tool]} )) || return 0
  # :A follows the Homebrew link, whose target has the version in its path.
  local -r stamp="# ${commands[$tool]:A}"
  local first_line=
  [[ -r $cache ]] && IFS= read -r first_line <$cache
  if [[ $first_line != $stamp || $cache -ot ${commands[$tool]:A} ]]; then
    mkdir -p ${cache:h}
    { print -r -- $stamp; "${@:2}" } >|$cache.$$ && mv -f $cache.$$ $cache || { rm -f $cache.$$; return 1 }
    zcompile -UR $cache
  fi
  source $cache
}

_elivagar_load_prompt() {
  (( ${+commands[oh-my-posh]} )) || return 0
  eval "$(oh-my-posh init zsh --config $ELIVAGAR_STATE/theme/elivagar.omp.json)"
}

# Inside tmux the terminal reports tmux itself; tell programs that true color works.
export COLORTERM=${COLORTERM:-truecolor}

_elivagar_load_prompt
_elivagar_source_cached zoxide zoxide init zsh
_elivagar_source_cached direnv direnv hook zsh
_elivagar_source_cached atuin atuin init zsh --disable-up-arrow
_elivagar_source_cached uv-completion uv generate-shell-completion zsh
