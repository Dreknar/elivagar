# Interactive shells. Everything else lives in the modules listed in .zimrc.

# --- PATH: here and not in .zshenv, because macOS reorders PATH in /etc/zprofile
typeset -gU path fpath
for brew_prefix in /opt/homebrew /home/linuxbrew/.linuxbrew /usr/local; do
  if [[ -x $brew_prefix/bin/brew ]]; then
    export HOMEBREW_PREFIX=$brew_prefix
    path=($brew_prefix/bin $brew_prefix/sbin $path)
    fpath=($brew_prefix/share/zsh/site-functions $fpath)
    break
  fi
done
unset brew_prefix
path=($HOME/.local/bin $path)

# --- History
HISTFILE=$HOME/.local/state/zsh/history
HISTSIZE=100000
SAVEHIST=100000
[[ -d ${HISTFILE:h} ]] || mkdir -p ${HISTFILE:h}
setopt EXTENDED_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS SHARE_HISTORY

# --- Editor
export EDITOR=${EDITOR:-fresh} VISUAL=${VISUAL:-fresh}
bindkey -e

# --- zimfw modules
export ZIM_HOME=$XDG_DATA_HOME/zim
ZSH_AUTOSUGGEST_MANUAL_REBIND=1
zstyle ':zim:zmodule' use 'git'
zstyle ':zim:completion' dumpfile $XDG_CACHE_HOME/zsh/zcompdump
[[ -d $XDG_CACHE_HOME/zsh ]] || mkdir -p $XDG_CACHE_HOME/zsh
if [[ ! $ZIM_HOME/init.zsh -nt $ZDOTDIR/.zimrc && -e $ZIM_HOME/zimfw.zsh ]]; then
  source $ZIM_HOME/zimfw.zsh init -q
fi
[[ -e $ZIM_HOME/init.zsh ]] && source $ZIM_HOME/init.zsh

# --- Up and down: earlier commands that contain the typed text
if (( ${+widgets[history-substring-search-up]} )); then
  for key in '^[[A' '^[OA' ${terminfo[kcuu1]:-}; do bindkey $key history-substring-search-up; done
  for key in '^[[B' '^[OB' ${terminfo[kcud1]:-}; do bindkey $key history-substring-search-down; done
  unset key
fi

# --- Settings of this machine, kept outside the repository
[[ -r $XDG_CONFIG_HOME/elivagar/local.zsh ]] && source $XDG_CONFIG_HOME/elivagar/local.zsh
