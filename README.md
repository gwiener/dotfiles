# Life on the Terminal

Personal macOS dotfiles — Ghostty, Neovim, ZSH, Starship, and friends.

Managed with [GNU Stow](https://www.gnu.org/software/stow/). Each folder is a
stow package mirroring the home directory structure. Install any package with:

    cd ~/DOTS && stow <package>

## Packages

| Package    | What                              |
|------------|-----------------------------------|
| ghostty    | Ghostty terminal configuration    |
| nvim       | Neovim config (Lazy.nvim)         |
| raycast    | Raycast shared scripts            |
| rex        | Rex multiplexer key bindings      |
| starship   | Starship prompt theme             |
| task       | TaskWarrior configuration & hooks |
| yazi       | Yazi file manager & previewers    |
| zsh        | ZSH plugin-based shell setup      |

## Yazi Markdown preview

Yazi previews Markdown with [leaf](https://leaf.rivolink.mg/)
(`brew install leaf-markdown-viewer`) via the `piper` plugin, switching leaf's
theme with the terminal's light/dark mode.

## Rich

[rich-cli](https://github.com/Textualize/rich-cli) renders Markdown, code, CSV
and more in the terminal. It's an alternative Yazi Markdown previewer
(`rich-preview`, commented out in `yazi.toml`), and ZSH aliases it as `rr` with
completion for files and options (`zsh/.../plugins/rich.zsh`).

rich-cli pins an old `rich` library without Markdown table support, so install
it as a uv tool with `rich` overridden:

    uv tool install rich-cli --overrides ~/.config/yazi/rich-cli-overrides.txt

## TaskWarrior domain tags

Projects are grouped into domains (e.g. `+work`, `+hack`) via tags. When a task
is added to or moved into a project, hooks automatically apply the domain tag
that all other tasks in that project share. This keeps projects cleanly
separated into domains without manually tagging every task. Domain tags are
configured in `task/.task/hooks/domains.conf`.
