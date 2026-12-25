# Aliases of the command line tools. Names are lowercase only.

# Drop the aliases with capital letters that other modules define.
unalias -m '*[A-Z]*'
# The utility module sets these for ls; eza gets its own set below.
unalias -m 'l' 'lm' 'lk' 'lx' 'lr' 'lc' 'df' 'du'

if (( ${+commands[eza]} )); then
  alias ls='eza --group-directories-first --icons=auto'
  alias ll='eza --group-directories-first --icons=auto --long --header --git --time-style=long-iso'
  alias la='ll --all'
  alias lt='eza --group-directories-first --icons=auto --tree --level=2'
fi

if (( ${+commands[bat]} )); then
  alias cat='bat --paging=never'
  export MANPAGER="sh -c 'col -bx | bat --language=man --plain'"
  export MANROFFOPT='-c'
fi

# zsh-you-should-use reads these as commands typed in full; it has nothing to teach here.
YSU_IGNORED_ALIASES=(ls ll la lt cat)

alias lg='lazygit'
alias lzd='lazydocker'
alias dc='docker compose'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias ta='tmux new-session -A -s main'
