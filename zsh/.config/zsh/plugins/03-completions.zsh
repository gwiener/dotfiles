# Show dotfiles in completion
_comp_options+=(globdots)

# Hide junk folders unless explicitly typed (_ignored retries without filter)
zstyle ':completion:*' ignored-patterns '.git' '.venv' '__pycache__' 'node_modules' '.mypy_cache' '.pytest_cache' '.ruff_cache' '.tox' '.eggs' '*.egg-info' '.DS_Store'
zstyle ':completion:*' completer _extensions _complete _ignored
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' menu no

# fzf-tab: override shell completions with a nice pulldown
source "/opt/homebrew/opt/fzf-tab/share/fzf-tab/fzf-tab.zsh"
zstyle ':fzf-tab:*' continuous-trigger '/'
zstyle ':fzf-tab:*' switch-group ',' '.'
# Inherit FZF_DEFAULT_OPTS (--color=16 follows light/dark) instead of fzf's dark default
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':completion:*:(task|tw):*' sort false

cached_init uv generate-shell-completion zsh && source "$REPLY"
