# Python for the terminal: the version managed by uv, or the one of the system.
# Only PATH of interactive shells changes, so the system and its scripts keep their own Python.

_elivagar_load_python() {
  local -r python_bin=$XDG_DATA_HOME/elivagar/python/bin
  local mode=managed
  [[ -r $ELIVAGAR_STATE/python ]] && mode=$(<$ELIVAGAR_STATE/python)
  path=(${path:#$python_bin})
  if [[ $mode == managed && -x $python_bin/python3 ]]; then
    path=($python_bin $path)
  fi
  rehash
}
_elivagar_load_python
