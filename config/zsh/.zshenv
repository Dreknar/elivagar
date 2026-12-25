# Read by every zsh, also by scripts: keep it small. Linked to ~/.zshenv.
export ELIVAGAR_HOME=${${(%):-%x}:A:h:h:h}
export XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$HOME/.cache}
export XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
export XDG_STATE_HOME=${XDG_STATE_HOME:-$HOME/.local/state}
export ELIVAGAR_STATE=$HOME/.local/state/elivagar
export ZDOTDIR=$XDG_CONFIG_HOME/zsh

# Ubuntu runs compinit in /etc/zsh/zshrc; the completion module does it later and once.
skip_global_compinit=1
