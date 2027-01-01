# shellcheck shell=bash
# Messages of install.sh and bin/elivagar. Works with the bash 3.2 of macOS.
# The 16 colors of the terminal stay readable on a dark and on a light background.
RESET='' BOLD='' DIM='' RED='' GREEN='' YELLOW='' BLUE='' MAGENTA='' CYAN=''
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  RESET=$'\033[0m' BOLD=$'\033[1m' DIM=$'\033[2m' RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m'
  BLUE=$'\033[34m' MAGENTA=$'\033[35m' CYAN=$'\033[36m'
fi
SIGN_GOOD='✓' SIGN_BAD='✗' SIGN_WARNING='!' SIGN_STEP='❯'
BOX_WIDTH=58
METER_WIDTH=12
WARNINGS=0
STEP=0
STEPS=0

# repeat <count> <text>
repeat() {
  local index
  for ((index = 0; index < $1; index++)); do printf '%s' "$2"; done
}

# box_line <color of the border> <text> [<text with colors>]: the plain text, in ASCII, gives the width.
box_line() {
  printf '%s│%s  %s%*s  %s│%s\n' "$1" "$RESET" "${3:-$2}" "$((BOX_WIDTH - 4 - ${#2}))" '' "$1" "$RESET"
}

# box <color> <sign> <title> [<command> <explanation>]...
box() {
  local color=$1 text
  printf '\n%s╭%s╮%s\n' "$color" "$(repeat "$BOX_WIDTH" ─)" "$RESET"
  # The sign takes one cell, like the x that stands for it in the width.
  box_line "$color" "x $3" "$color$2 $RESET$BOLD$3$RESET"
  shift 3
  while (($# > 1)); do
    text="$(printf '  %-22s %s' "$1" "$2")"
    box_line "$color" "$text" "$(printf '  %s%-22s%s %s' "$CYAN" "$1" "$RESET" "$2")"
    shift 2
  done
  printf '%s╰%s╯%s\n' "$color" "$(repeat "$BOX_WIDTH" ─)" "$RESET"
}

# banner <subtitle>: the name, the version and the colors of the terminal.
banner() {
  local version title color dots=''
  version="$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' "$REPOSITORY/CHANGELOG.md" | head -n 1)"
  title="Elivagar $version"
  if [[ -n $RESET ]]; then
    for color in "$RED" "$YELLOW" "$GREEN" "$CYAN" "$BLUE" "$MAGENTA"; do dots+="$color● "; done
  else
    dots='            '
  fi
  printf '%s╭%s╮%s\n' "$CYAN" "$(repeat "$BOX_WIDTH" ─)" "$RESET"
  box_line "$CYAN" "$(printf '%-43s%-11s' "$title" '')" "$(printf '%s%-42s%s%s%s' "$BOLD" "$title" "$RESET" "$dots" "$RESET")"
  box_line "$CYAN" "$1" "$DIM$1$RESET"
  printf '%s╰%s╯%s\n' "$CYAN" "$(repeat "$BOX_WIDTH" ─)" "$RESET"
}

info() { printf '\n%s%s %s%s%s\n' "$CYAN" "$SIGN_STEP" "$RESET$BOLD" "$*" "$RESET"; }

# The same with a number, when STEPS says how many there are.
step() {
  STEP=$((STEP + 1))
  printf '\n%s%s %s%s%s %s%s/%s%s\n' "$CYAN" "$SIGN_STEP" "$RESET$BOLD" "$*" "$RESET" "$DIM" "$STEP" "$STEPS" "$RESET"
}

pass() { printf '  %s%s%s %s\n' "$GREEN" "$SIGN_GOOD" "$RESET" "$*"; }
fail() { printf '  %s%s%s %s\n' "$RED" "$SIGN_BAD" "$RESET" "$*"; }
note() { printf '  %s·%s %s\n' "$DIM" "$RESET" "$*"; }
warn() {
  WARNINGS=$((WARNINGS + 1))
  printf '  %s%s %s%s\n' "$YELLOW" "$SIGN_WARNING" "$*" "$RESET" >&2
}

# row <sign> <name> <value>: one line of a list with two columns.
row() { printf '  %s%s %s%-8s%s %s\n' "$1" "$RESET" "$CYAN" "$2" "$RESET" "$3"; }

# usage_line <arguments> <explanation>
usage_line() { printf '  %s%-24s%s %s\n' "$CYAN" "$1" "$RESET" "$2"; }

# meter <part> <whole>: a bar that is full when every part is there. Only with colors.
meter() {
  local filled=$((METER_WIDTH * $1 / $2)) color=$GREEN
  [[ -n $RESET ]] || return 0
  if (($1 < $2)); then color=$YELLOW; fi
  printf '%s%s%s%s%s ' "$color" "$(repeat "$filled" ━)" "$RESET$DIM" "$(repeat "$((METER_WIDTH - filled))" ━)" "$RESET"
}

# Print a path with ~ for the home directory.
short_path() {
  case $1 in
    "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;;
    *) printf '%s' "$1" ;;
  esac
}

has() { command -v "$1" >/dev/null 2>&1; }
