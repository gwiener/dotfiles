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

# Cache the shell code a tool generates (e.g. `eval "$(tool init zsh)"`), so the
# tool doesn't run on every new shell. The cache is keyed on the resolved binary
# path, its mtime and the full command line: it regenerates exactly when the tool
# is upgraded/replaced or the arguments change, so it can't go stale.
# Sets REPLY to the cache file; the caller sources it at top level, so code that
# declares variables behaves as it would under a top-level eval:
#   cached_init uv generate-shell-completion zsh && source "$REPLY"
# If the cache can't be written, REPLY falls back to a temporary file.
zmodload -F zsh/stat b:zstat
cached_init() {
  REPLY=""
  local bin="${commands[$1]:A}"
  [[ -n "$bin" ]] || return 1
  local -a mtime
  zstat -A mtime +mtime -- "$bin" || return 1
  local key="# cached_init: $bin $mtime[1] $*"
  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
  local name="${${(j:_:)@}//[^[:alnum:]_-]/_}"
  local cache="$cache_dir/$name.zsh"
  local header=""
  [[ -r "$cache" ]] && read -r header < "$cache"
  if [[ "$header" != "$key" ]]; then
    local output
    output="$("$@")" || return 1
    if mkdir -p "$cache_dir" && print -r -- "$key"$'\n'"$output" > "$cache.tmp" \
        && mv -f "$cache.tmp" "$cache"; then
      zcompile "$cache"
    else
      cache="$(mktemp -t cached_init)" || return 1
      print -r -- "$output" > "$cache"
    fi
  fi
  REPLY="$cache"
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

