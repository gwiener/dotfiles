alias rr=rich

# rich-cli's Click completion (_rich) yields nothing for its PATH argument,
# so complete files there and delegate only options to Click.
# The first _rich call (autoload) runs the completion and defines _rich_completion;
# later _rich calls would re-run compdef, so call _rich_completion directly.
_rich_or_files() {
  if [[ $PREFIX == -* ]]; then
    if (( $+functions[_rich_completion] )); then
      _rich_completion "$@"
    else
      _rich "$@"
    fi
  else
    _files
  fi
}
compdef _rich_or_files rich
