#!/usr/bin/env bash
# Checks the repository without touching the real home directory.
# Needs zsh, git, curl and python3; shellcheck and ruff are used when they are installed.
set -euo pipefail

REPOSITORY="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
cd "$REPOSITORY"

step() { printf '==> %s\n' "$*"; }
abort() {
  printf 'FAILED: %s\n' "$*" >&2
  exit 1
}

step "themes match the palette"
python3 scripts/build_themes.py --check

step "shell syntax"
for file in config/zsh/.z* config/zsh/modules/*/init.zsh; do
  zsh --no-exec "$file"
done
bash -n install.sh bin/elivagar scripts/messages.sh
if command -v shellcheck >/dev/null; then
  shellcheck -x install.sh bin/elivagar scripts/messages.sh tests/run_checks.sh
fi
if command -v ruff >/dev/null; then
  ruff check --quiet scripts bin/pretty tests
fi

step "pretty"
python3 tests/test_pretty.py

step "installation in a new home directory"
export HOME="$SANDBOX/home"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME ZDOTDIR ELIVAGAR_HOME
mkdir -p "$HOME/.config/lazygit"
printf '[user]\n\tname = Test User\n\temail = test@example.com\n' >"$HOME/.gitconfig"
echo 'echo old' >"$HOME/.zshrc"
echo 'old: true' >"$HOME/.config/lazygit/config.yml"
before="$(cd "$HOME" && find . | sort)"

./install.sh --dry-run --no-packages >/dev/null
[[ "$(cd "$HOME" && find . | sort)" == "$before" ]] || abort "--dry-run changed files"

./install.sh --no-packages >/dev/null
[[ "$(git config user.name)" == "Test User" ]] || abort "the git identity was lost"
[[ -L $HOME/.zshenv && -e $HOME/.local/state/elivagar/theme/shell.zsh ]] || abort "links are missing"
cp "$HOME/.local/state/elivagar/links" "$SANDBOX/links"
./install.sh --no-packages >/dev/null
cmp -s "$HOME/.local/state/elivagar/links" "$SANDBOX/links" || abort "the second run changed the links"

step "modules of an older zimfw setup"
rm -rf "$HOME/.local/share/zim/modules/completion/.git" "$HOME/.local/share/zim/init.zsh"
output="$(./install.sh --no-packages 2>&1)"
[[ $output != *'not installed using git'* ]] || abort "zimfw refuses an old module"
[[ -e $HOME/.local/share/zim/modules/completion/.git ]] || abort "the old module was not replaced"

step "zsh starts and the variants switch"
"$HOME/.local/bin/elivagar" light >/dev/null
output="$(zsh -ic 'print -r -- "$BAT_THEME|$aliases[gs]|$+functions[sql]"' 2>/dev/null | tail -1)"
[[ $output == *'Elivagar Light|git status|1' ]] || abort "unexpected shell: $output"

step "pretty output"
# script gives the shell a terminal; its options differ on macOS.
run_in_terminal() {
  if [[ $OSTYPE == darwin* ]]; then
    script -q /dev/null zsh -ic "$1" </dev/null 2>/dev/null
  else
    script -qec "zsh -ic '$1'" /dev/null </dev/null 2>/dev/null
  fi
}
[[ "$(run_in_terminal 'df -h /')" == *╭* ]] || abort "df shows no table in a terminal"
[[ "$(run_in_terminal 'ELIVAGAR_PRETTY=0; df -h /')" != *╭* ]] || abort "ELIVAGAR_PRETTY=0 is ignored"
[[ "$(zsh -ic 'df -h /' 2>/dev/null)" != *╭* ]] || abort "df shows a table in a pipe"
zsh -ic 'df /nonexistent' >/dev/null 2>&1 && abort "the exit code of df was lost"
doctor="$("$HOME/.local/bin/elivagar" doctor 2>&1 || true)"
[[ $doctor == *'✓ links '*' of '* && $doctor != *$'\033'* ]] || abort "unexpected doctor: $doctor"

step "uninstallation"
./install.sh --uninstall >/dev/null
grep -q 'Test User' "$HOME/.gitconfig" || abort ".gitconfig was not restored"
grep -q 'old: true' "$HOME/.config/lazygit/config.yml" || abort "config.yml was not restored"
[[ ! -e $HOME/.zshenv && ! -L $HOME/.zshenv ]] || abort "links are left"

echo "all checks passed"
