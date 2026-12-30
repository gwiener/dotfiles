# fnm: fast Node version manager (replaces nvm, which added ~500 ms per shell)
# - Default version: `fnm default <ver>`; per-project pin: a .node-version or .nvmrc file
# - local strategy: the cd hook only checks the current dir for a version file,
#   so cd elsewhere costs nothing; --resolve-engines=false keeps package.json alone
#   from triggering it
eval "$(fnm env --use-on-cd --version-file-strategy=local --resolve-engines=false --corepack-enabled --shell zsh)"
