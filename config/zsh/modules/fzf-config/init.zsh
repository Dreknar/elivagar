# fzf sources, previews and fzf-tab. Colors come from the theme module.

() {
  local -r list_files='fd --hidden --follow --exclude .git --strip-cwd-prefix'
  local -r show_directory='eza --tree --level=2 --icons=always --color=always --group-directories-first'
  local -r show_file='bat --color=always --style=numbers --line-range=:300'

  export FZF_DEFAULT_COMMAND="$list_files --type file"
  export FZF_CTRL_T_COMMAND="$list_files --type file --type directory"
  export FZF_ALT_C_COMMAND="$list_files --type directory"
  export FZF_CTRL_T_OPTS="--preview 'if [ -d {} ]; then $show_directory {}; else $show_file {}; fi' --bind 'ctrl-/:toggle-preview'"
  export FZF_ALT_C_OPTS="--preview '$show_directory {}' --bind 'ctrl-/:toggle-preview'"

  # Tab: fzf-tab shows every completion list in fzf; < and > switch between groups.
  zstyle ':completion:*' menu no
  zstyle ':completion:*:descriptions' format '[%d]'
  zstyle ':completion:*:git-checkout:*' sort false
  zstyle ':fzf-tab:*' use-fzf-default-opts yes
  zstyle ':fzf-tab:*' switch-group '<' '>'
  zstyle ':fzf-tab:complete:(cd|z|ls|eza):*' fzf-preview "$show_directory \$realpath"
  zstyle ':fzf-tab:complete:(cat|bat|fresh|csv|json|sql|lint):*' fzf-preview \
    "if [ -d \$realpath ]; then $show_directory \$realpath; else $show_file \$realpath; fi"
}
