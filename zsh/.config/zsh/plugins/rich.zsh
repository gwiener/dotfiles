alias rr=rich

# rich-cli's Click completion yields nothing for its PATH argument,
# so complete files there and delegate only options to Click.
# rich-cli is a uv tool (no completion file), so generate Click's completion
# on first use; the eval runs compdef _rich_completion, so re-register ours.
_rich_or_files() {
  if [[ $PREFIX == -* ]]; then
    if (( ! $+functions[_rich_completion] )); then
      eval "$(_RICH_COMPLETE=zsh_source rich)"
      compdef _rich_or_files rich
    fi
    _rich_completion "$@"
  else
    _files
  fi
}
compdef _rich_or_files rich
