# Tables of everyday commands get borders and colors. Only for a terminal: pipes, files and scripts get the
# original output. `command df` shows it once, and ELIVAGAR_PRETTY=0 in local.zsh turns this off.

# _elivagar_pretty <kind> <command> [argument]...: run a command and keep its exit code.
_elivagar_pretty() {
  local -r kind=$1
  shift
  if [[ -t 1 && ${ELIVAGAR_PRETTY:-1} != 0 && -x $HOME/.local/bin/pretty ]]; then
    command "$@" | $HOME/.local/bin/pretty --as $kind
    return $pipestatus[1]
  fi
  command "$@"
}

df() { _elivagar_pretty table df "${@:--h}" }
# "ww" asks for whole command lines, and a table would cut them.
ps() { if [[ "$*" == *ww* ]]; then command ps "$@"; else _elivagar_pretty table ps "$@"; fi }
(( ${+commands[free]} )) && free() { _elivagar_pretty table free "${@:--h}" }

# With arguments env runs a program.
env() { if (( $# )); then command env "$@"; else _elivagar_pretty env env; fi }

# Only lists; everything else may ask questions or never end.
docker() {
  case "${1:-} ${2:-}" in
    'ps '* | 'images '* | 'container ls' | 'image ls' | 'volume ls' | 'network ls' | 'context ls' | 'compose ps' | \
      'compose ls') _elivagar_pretty table docker "$@" ;;
    *) command docker "$@" ;;
  esac
}
