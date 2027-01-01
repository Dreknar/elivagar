# Short commands for data files, code checks and the file manager.

# csv <file>: browse a CSV or TSV file as a table.
csv() {
  local -a options
  [[ ${1:-} == *.tsv ]] && options=(--tab-separated)
  csvlens $options "$@"
}

# json <file>: explore JSON and try jq filters live.
json() { jnv "$@" }

# sql <file> [query]: open a CSV, JSON or Parquet file in DuckDB as the table `data`.
sql() {
  if [[ ! -r ${1:-} ]]; then
    print -u2 'usage: sql <file.csv|file.json|file.parquet> [query]'
    return 2
  fi
  local -r file=${${1:A}//\'/\'\'}
  local -r view="CREATE VIEW data AS SELECT * FROM '$file'"
  if [[ -n ${2:-} ]]; then
    duckdb -cmd "$view" -c "$2"
  else
    print -r -- "Table \`data\` is ${1:t}. Try: SELECT * FROM data LIMIT 10;"
    duckdb -cmd "$view"
  fi
}

# lint <file>...: check each file with the tool for its type.
lint() {
  if (( ! $# )); then
    print -u2 'usage: lint <file>...'
    return 2
  fi
  local file
  local -i failed=0
  for file in "$@"; do
    case ${file:t:l} in
      *.py | *.ipynb) ruff check -- $file ;;
      *.sql) sqlfluff lint $file ;;
      dockerfile | dockerfile.* | *.dockerfile) hadolint $file ;;
      *.yaml | *.yml) yamlfmt -lint $file ;;
      *.json) jq empty $file ;;
      *.md) markdownlint-cli2 $file ;;
      *.zsh | .zshrc | .zshenv | .zimrc) zsh --no-exec $file ;;
      *.sh | *.bash) shellcheck $file ;;
      *)
        print -u2 "lint: no tool for $file"
        false
        ;;
    esac && print -P "%F{green}✓%f ${file//\%/%%}" || { print -P "%F{red}✗%f ${file//\%/%%}"; failed=1 }
  done
  return $failed
}

# leaks: look for passwords and tokens in the staged changes, before they get into a commit.
leaks() { git diff --staged "$@" | betterleaks stdin --redact --no-banner }

# y [directory]: open yazi and stay in the directory where you leave it.
y() {
  local -r cwd_file=$(mktemp -t yazi-cwd.XXXXXX)
  local cwd
  command yazi "$@" --cwd-file=$cwd_file
  cwd=$(<$cwd_file)
  rm -f -- $cwd_file
  [[ -n $cwd && $cwd != $PWD ]] && builtin cd -- $cwd
  return 0
}
