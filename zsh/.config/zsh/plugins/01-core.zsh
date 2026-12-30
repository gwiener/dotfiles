autoload -Uz compinit
# Full compinit (security audit + scan fpath for new completions) at most once a day;
# otherwise trust the dump with -C (~10 ms instead of ~20 ms).
# Touch the dump after a full run, since compinit rewrites it only when fpath changed.
() {
  local dump="${ZDOTDIR:-$HOME}/.zcompdump"
  local -a fresh_dump=(${~dump}(N.mh-24))
  if (( $#fresh_dump )); then
    compinit -C -d "$dump"
  else
    compinit -d "$dump" && touch "$dump"
  fi
}

PATH="$HOME/.local/bin:$PATH"

export EDITOR=nvim
alias v=nvim

# Capture initial directory as workspace root (VS Code)
if [[ -z "$WORKSPACE_ROOT" ]]; then
  export WORKSPACE_ROOT="$PWD"
fi

dark() {
  defaults read -g AppleInterfaceStyle 2>/dev/null | grep -q Dark
}

appear() {
  $(dark) && echo "dark" || echo "light"
}

