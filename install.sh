#!/usr/bin/env bash
# Elivagar installer for macOS and Linux: packages, links, themes, Python, zsh plugins.
# Safe to run again. Works with the bash 3.2 of macOS.
set -euo pipefail

REPOSITORY="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="$HOME/.local/state/elivagar"
LINKS="$STATE/links"
FONT_URL="https://github.com/subframe7536/Maple-font/releases/download/v7.9/MapleMono-NF-unhinted.zip"
FONT_SHA256="8248d6260660be1066b5ebe90d25131582df8383f38db1c284dd1f2dc9d2b46e"
PACKAGES=1
DRY_RUN=0
UNINSTALL=0
RETIRED=''
LINKED=0
LINKS_KEPT=0

# shellcheck source=scripts/messages.sh
source "$REPOSITORY/scripts/messages.sh"

show_usage() {
  printf '%susage%s  ./install.sh [options]\n\n' "$BOLD" "$RESET"
  usage_line "--dry-run" "show every step and change nothing"
  usage_line "--no-packages" "skip Homebrew, the font and Python: only links, themes and zsh plugins"
  usage_line "--uninstall" "remove the links and restore the files that were there before"
}

for argument in "$@"; do
  case $argument in
    --dry-run) DRY_RUN=1 ;;
    --no-packages) PACKAGES=0 ;;
    --uninstall) UNINSTALL=1 ;;
    -h | --help)
      show_usage
      exit
      ;;
    *)
      show_usage >&2
      exit 2
      ;;
  esac
done

# Run a command, or only print it with --dry-run.
run() {
  if ((DRY_RUN)); then
    note "would run: $*"
  else
    "$@"
  fi
}

# ---------------------------------------------------------------- links
# $STATE/links has one line for each link: path, target, and what was there before,
# as `none`, `link:<target>` or `file:<backup>`. --uninstall reads it back.
record() {
  ((DRY_RUN)) && return
  mkdir -p "$STATE"
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >>"$LINKS"
}

is_recorded() {
  [[ -r $LINKS ]] && cut -f1 "$LINKS" | grep -qxF "$1"
}

# Move an existing path out of the way and leave a note about it in RETIRED.
retire() {
  local path=$1 backup=$1.bak
  RETIRED=none
  if [[ -L $path ]]; then
    RETIRED="link:$(readlink "$path")"
    note "an older link goes: $(short_path "$path") to $(short_path "$(readlink "$path")")"
    run rm "$path"
  elif [[ -e $path ]]; then
    [[ -e $backup || -L $backup ]] && backup=$backup.$(date +%Y%m%d%H%M%S)
    RETIRED="file:$backup"
    note "your $(short_path "$path") is kept as $(short_path "$backup")"
    run mv "$path" "$backup"
  fi
}

# link <target> <path>
link() {
  local target=$1 path=$2 previous
  if [[ -L $path && $(readlink "$path") == "$target" ]]; then
    is_recorded "$path" || record "$path" "$target" none
    LINKS_KEPT=$((LINKS_KEPT + 1))
    return
  fi
  retire "$path"
  previous=$RETIRED
  run mkdir -p "$(dirname "$path")"
  run ln -s "$target" "$path"
  LINKED=$((LINKED + 1))
  # After a move of the repository the first record is still the right one to restore.
  if is_recorded "$path"; then
    ((DRY_RUN)) && return
    awk -F '\t' -v OFS='\t' -v path="$path" -v target="$target" \
      '$1 == path { $2 = target } { print }' "$LINKS" >"$LINKS.new"
    mv "$LINKS.new" "$LINKS"
  else
    record "$path" "$target" "$previous"
  fi
}

# Files of an older setup that would hide the new ones. Recorded with the target `-`.
put_aside() {
  local path=$1
  [[ -e $path || -L $path ]] || return 0
  retire "$path"
  record "$path" - "$RETIRED"
}

uninstall() {
  local path target previous
  banner "removal of the links; your old files come back"
  info "Links"
  if [[ ! -r $LINKS ]]; then
    warn "nothing to remove: $LINKS does not exist"
    exit 1
  fi
  # Newest first: links inside a directory go before the directory itself.
  while IFS=$'\t' read -r path target previous; do
    if [[ $target != - ]]; then
      if [[ -L $path && $(readlink "$path") == "$target" ]]; then
        run rm "$path"
        ((DRY_RUN)) || rmdir "$(dirname "$path")" 2>/dev/null || true
      elif [[ -e $path || -L $path ]]; then
        warn "left alone, it changed since the installation: $path"
        continue
      fi
    elif [[ -e $path || -L $path ]]; then
      warn "left alone, it exists again: $path (before the installation: $previous)"
      continue
    fi
    case $previous in
      link:*)
        pass "restored the link $(short_path "$path")"
        run mkdir -p "$(dirname "$path")"
        run ln -s "${previous#link:}" "$path"
        ;;
      file:*)
        if [[ -e ${previous#file:} ]]; then
          pass "restored $(short_path "$path")"
          run mkdir -p "$(dirname "$path")"
          run mv "${previous#file:}" "$path"
        else
          warn "the backup is gone: ${previous#file:}"
        fi
        ;;
    esac
  done < <(awk '{ line[NR] = $0 } END { for (i = NR; i > 0; i--) print line[i] }' "$LINKS")
  run rm -f "$LINKS" "$STATE/theme" "$STATE/variant" "$STATE/python"
  has bat && run bat cache --clear >/dev/null
  ((DRY_RUN)) || pass "every link of Elivagar is gone"
  info "These stay, because other things may use them"
  row " " packages "brew bundle list --file \"$(short_path "$REPOSITORY")/Brewfile\""
  row " " python "uv python uninstall $(<"$REPOSITORY/config/uv/.python-version"); uv tool uninstall sqlfluff harlequin"
  row " " data "$(short_path "$DATA_HOME")/elivagar, zim and fonts/maple-mono-nf"
  row " " settings "$(short_path "$CONFIG_HOME/git/config.local"), $(short_path "$CONFIG_HOME/elivagar/local.zsh")"
  row " " history "$(short_path "$HOME/.local/state/zsh/history")"
  box "$GREEN" "$SIGN_GOOD" "Elivagar is removed" "a new terminal" "uses your old settings"
}

# ---------------------------------------------------------------- packages
load_brew() {
  local brew
  for brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x $brew ]]; then
      eval "$("$brew" shellenv bash)"
      return
    fi
  done
  has brew
}

install_packages() {
  step "Packages"
  if ! load_brew; then
    note "Homebrew comes first"
    if ((DRY_RUN)); then
      note "would install Homebrew and every package in Brewfile"
      return
    fi
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew || {
      warn "Homebrew is installed, but brew was not found"
      exit 1
    }
  fi
  # Earlier versions of Elivagar took oh-my-posh from its own tap; homebrew-core has it now.
  if brew list --formula --full-name 2>/dev/null | grep -qx 'jandedobbeleer/oh-my-posh/oh-my-posh'; then
    note "oh-my-posh moves from its own tap to homebrew-core"
    run brew uninstall jandedobbeleer/oh-my-posh/oh-my-posh
    run brew untap jandedobbeleer/oh-my-posh
  fi
  if run brew bundle install --no-upgrade --file "$REPOSITORY/Brewfile"; then
    ((DRY_RUN)) || pass "every package of the Brewfile"
  else
    warn "some packages were not installed; run ./install.sh again later"
  fi
}

# Homebrew installs the font on macOS.
install_font() {
  local directory="$DATA_HOME/fonts/maple-mono-nf" archive
  [[ $OSTYPE == darwin* ]] && return
  step "Font"
  if [[ -d $directory ]]; then
    pass "Maple Mono NF is there already"
    return
  fi
  if ((DRY_RUN)); then
    note "would download $FONT_URL to $directory"
    return
  fi
  archive="$(mktemp)"
  if ! curl -fsSL -o "$archive" "$FONT_URL"; then
    warn "the font was not downloaded; run ./install.sh again later"
  elif ! echo "$FONT_SHA256  $archive" | sha256sum --check --status; then
    warn "the font has a wrong checksum and was not installed"
  else
    mkdir -p "$directory"
    if has unzip; then
      unzip -qo "$archive" -d "$directory"
    else
      python3 -m zipfile -e "$archive" "$directory"
    fi
    if has fc-cache; then
      fc-cache -f "$directory"
    fi
    pass "Maple Mono NF in $(short_path "$directory")"
  fi
  rm -f "$archive"
}

# ---------------------------------------------------------------- configuration
# Identity, signing, credentials and addresses belong to this machine, not to the repository.
migrate_git_identity() {
  local source=$1 local_config="$CONFIG_HOME/git/config.local" entry key
  [[ -f $source && ! -e $local_config ]] || return 0
  has git || return 0
  # The shared config of an earlier Elivagar has nothing to move.
  git config --file "$source" --null --name-only --get-regexp \
    '^(user|gpg|credential|includeif|url|safe|github)\.|^(commit|tag)\.gpgsign$' >/dev/null 2>&1 || return 0
  note "your git identity moves from $(short_path "$source") to $(short_path "$local_config")"
  ((DRY_RUN)) && return
  mkdir -p "$(dirname "$local_config")"
  while IFS= read -r -d '' entry; do
    key=${entry%%$'\n'*}
    if [[ $entry == *$'\n'* ]]; then
      git config --file "$local_config" --add "$key" "${entry#*$'\n'}"
    else
      git config --file "$local_config" --add "$key" true
    fi
  done < <(git config --file "$source" --null --get-regexp \
    '^(user|gpg|credential|includeif|url|safe|github)\.|^(commit|tag)\.gpgsign$')
}

# Programs that rewrite their own configuration get a file of their own instead of a link.
write_once() {
  local path=$1 content=$2
  if [[ -e $path ]]; then
    return 1
  fi
  if ((DRY_RUN)); then
    note "would write $path"
    return
  fi
  mkdir -p "$(dirname "$path")"
  printf '%s\n' "$content" >"$path"
  pass "new file $(short_path "$path")"
}

link_configuration() {
  local name legacy iterm_profiles zsh_directory git_directory="$CONFIG_HOME/git"
  local theme="$STATE/theme" config="$REPOSITORY/config"

  step "Links"
  zsh_directory="$(cd "$CONFIG_HOME/zsh" 2>/dev/null && pwd -P || echo "$HOME")"
  # Directories below hold several links, so a link of an older setup in their place has to go.
  [[ -L $git_directory ]] && git_directory="$(cd "$git_directory" 2>/dev/null && pwd -P || echo /nonexistent)"
  for name in git bat btop lazygit lazydocker yazi atuin fresh tmux uv sqlfluff; do
    [[ -L $CONFIG_HOME/$name ]] && put_aside "$CONFIG_HOME/$name"
  done
  if [[ -f $git_directory/config.local && ! -e $CONFIG_HOME/git/config.local ]]; then
    run mkdir -p "$CONFIG_HOME/git"
    run cp "$git_directory/config.local" "$CONFIG_HOME/git/config.local"
  fi
  migrate_git_identity "$HOME/.gitconfig"
  migrate_git_identity "$git_directory/config"
  for legacy in .zshrc .zimrc .zprofile .zlogin .gitconfig; do
    put_aside "$HOME/$legacy"
  done

  link "$REPOSITORY/bin/elivagar" "$HOME/.local/bin/elivagar"
  link "$REPOSITORY/bin/pretty" "$HOME/.local/bin/pretty"
  link "$config/zsh/.zshenv" "$HOME/.zshenv"
  link "$config/zsh" "$CONFIG_HOME/zsh"
  link "$config/git/config" "$CONFIG_HOME/git/config"
  link "$config/git/ignore" "$CONFIG_HOME/git/ignore"
  link "$config/bat/config" "$CONFIG_HOME/bat/config"
  link "$REPOSITORY/themes/dark/syntax.tmTheme" "$CONFIG_HOME/bat/themes/Elivagar Dark.tmTheme"
  link "$REPOSITORY/themes/light/syntax.tmTheme" "$CONFIG_HOME/bat/themes/Elivagar Light.tmTheme"
  link "$config/lazygit/config.yml" "$CONFIG_HOME/lazygit/config.yml"
  link "$config/yazi/yazi.toml" "$CONFIG_HOME/yazi/yazi.toml"
  link "$theme/yazi.toml" "$CONFIG_HOME/yazi/theme.toml"
  link "$config/atuin/config.toml" "$CONFIG_HOME/atuin/config.toml"
  link "$theme/atuin.toml" "$CONFIG_HOME/atuin/themes/elivagar.toml"
  link "$config/tmux/tmux.conf" "$CONFIG_HOME/tmux/tmux.conf"
  link "$theme/btop.theme" "$CONFIG_HOME/btop/themes/elivagar.theme"
  link "$theme/fresh.json" "$CONFIG_HOME/fresh/themes/elivagar.json"
  link "$config/uv/.python-version" "$CONFIG_HOME/uv/.python-version"
  link "$config/sqlfluff/.sqlfluff" "$CONFIG_HOME/sqlfluff/.sqlfluff"
  link "$config/duckdb/.duckdbrc" "$HOME/.duckdbrc"

  iterm_profiles="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
  if [[ -d $(dirname "$iterm_profiles") ]]; then
    link "$REPOSITORY/themes/iterm2.json" "$iterm_profiles/elivagar.json"
  fi
  if ((DRY_RUN == 0)); then
    if ((LINKS_KEPT)); then pass "$LINKS_KEPT links were right already"; fi
    if ((LINKED)); then pass "$LINKED new links from your home directory to $(short_path "$REPOSITORY")"; fi
  fi

  migrate_history "$zsh_directory"
  write_once "$CONFIG_HOME/fresh/config.json" "$(<"$config/fresh/config.json")" ||
    grep -q 'elivagar' "$CONFIG_HOME/fresh/config.json" ||
    warn "Fresh keeps its own theme; pick elivagar in its command palette"
  write_once "$CONFIG_HOME/btop/btop.conf" $'color_theme = "elivagar"\ntheme_background = false\ntruecolor = true' ||
    grep -q '^color_theme = "elivagar"' "$CONFIG_HOME/btop/btop.conf" ||
    warn "btop keeps its own theme; set color_theme = \"elivagar\" in $CONFIG_HOME/btop/btop.conf"
  write_once "$CONFIG_HOME/elivagar/local.zsh" '# Settings of this machine: extra PATH entries, tokens, aliases. Not part of the repository.' || true
}

# The shell history moves to one place; atuin gets a copy for Ctrl-R. The old file stays.
migrate_history() {
  local history="$HOME/.local/state/zsh/history" old
  [[ -e $history ]] && return
  for old in "$1/.zsh_history" "$1/.zhistory" "$HOME/.zsh_history" "$HOME/.zhistory"; do
    [[ -s $old ]] || continue
    note "your shell history is copied from $(short_path "$old")"
    run mkdir -p "$(dirname "$history")"
    run cp -p "$old" "$history"
    if has atuin; then
      HISTFILE="$history" run atuin import zsh >/dev/null 2>&1 || warn "atuin did not import the history"
    fi
    return
  done
}

# ---------------------------------------------------------------- zsh
install_zsh_plugins() {
  local zim_home="$DATA_HOME/zim" zsh_bin=/bin/zsh
  # Compile with the zsh that the terminal runs: it ignores files compiled by another version.
  if [[ $OSTYPE != darwin* ]]; then
    zsh_bin="$(command -v zsh)" || {
      warn "zsh was not found; install it and run ./install.sh again"
      return
    }
  fi
  step "zsh plugins"
  if ((DRY_RUN)); then
    note "would install zimfw and the modules of .zimrc in $(short_path "$zim_home")"
    return
  fi
  if [[ ! -e $zim_home/zimfw.zsh ]]; then
    curl -fsSL --create-dirs -o "$zim_home/zimfw.zsh" \
      https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh || {
        warn "zimfw was not downloaded; run ./install.sh again later"
        return
      }
  fi
  # An older setup leaves modules that zimfw downloaded without git, and zimfw refuses to use them. "reinstall"
  # replaces only modules that fail its check. Other errors, such as a failed download, stay visible.
  # shellcheck disable=SC2016 # expanded by zsh
  if ELIVAGAR_HOME="$REPOSITORY" ZIM_HOME="$zim_home" ZDOTDIR="$CONFIG_HOME/zsh" "$zsh_bin" -fc '
    zimfw() { source $ZIM_HOME/zimfw.zsh "$@" }
    zstyle ":zim:zmodule" use git
    zimfw upgrade -q
    zimfw install -q 2>&1 | grep -v -e "was not installed using git" -e "^Failed to source"
    zimfw reinstall -q 2>&1 | grep -v "was not installed using git"
    (( pipestatus[1] == 0 )) && zimfw clean-compiled -q && zimfw compile -q'; then
    pass "zimfw and the modules of .zimrc"
  else
    warn "some zsh plugins were not installed; run ./install.sh again later"
  fi
  if [[ $(basename "${SHELL:-}") != zsh ]]; then
    warn "your login shell is ${SHELL:-unknown}; to use zsh, run:"
    grep -qxF "$zsh_bin" /etc/shells 2>/dev/null || echo "    echo $zsh_bin | sudo tee -a /etc/shells"
    echo "    chsh -s $zsh_bin"
  fi
}

if ((UNINSTALL)); then
  uninstall
  exit
fi

banner "installation of the terminal setup"
if ((DRY_RUN)); then note "a trial run: nothing changes"; fi
STEPS=3
if ((PACKAGES)); then
  STEPS=5
  [[ $OSTYPE == darwin* ]] || STEPS=6
  install_packages
  install_font
else
  load_brew || true
fi
link_configuration
step "Colors"
if [[ ! -e $STATE/variant ]]; then
  run "$REPOSITORY/bin/elivagar" auto
else
  run "$REPOSITORY/bin/elivagar" "$(<"$STATE/variant")"
fi
if has bat; then
  if ((DRY_RUN)); then
    note "would build the themes of bat"
  else
    bat cache --build >/dev/null
    pass "both variants for bat"
  fi
fi
if ((PACKAGES)); then
  step "Python"
  run "$REPOSITORY/bin/elivagar" python install || true
fi
install_zsh_plugins
if ((DRY_RUN)); then
  box "$GREEN" "$SIGN_GOOD" "Nothing was changed" "./install.sh" "does all of this"
  exit
fi
title="Elivagar is ready"
color=$GREEN sign=$SIGN_GOOD
if ((WARNINGS)); then
  title="Elivagar is installed; read the warnings above" color=$YELLOW sign=$SIGN_WARNING
fi
box "$color" "$sign" "$title" "a new terminal" "starts with the new look" \
  "elivagar doctor" "checks the setup" "elivagar dark | light" "switches the colors"
