# Folio on Hyprland

Home Manager installs the Linux and common files from `seg6/dotfiles` at
`e3e05891`, adapted for tuna. The flake is self-contained. Dotter and the
original checkout are unnecessary.

Hyprland keeps tuna's monitor modes, AMD graphics defaults, touchpad gesture,
KWallet integration and layout switcher. Folio runs as `desktop-shell.service`
and handles the bar, launcher, notifications and screen lock. Noctalia is
installed as a manual service. Starting either service stops the other.
Log out and back in after the first activation so the new session environment
and portal choices take effect.

| Shortcut | Action |
| --- | --- |
| Super + Space or Tab | Open Folio |
| Super + / | Show Folio shortcuts |
| Super + Return | Launch Kitty |
| Super + Shift + F | Launch Helium |
| Super + X | Open Vicinae |
| Super + E | Open Dolphin |
| Super + Shift + V | Search clipboard history |
| Super + Shift + B | Toggle Folio's animated focus ring |
| Super + T | Cycle palettes |
| Super + grave | Cycle empty desktop views |
| Super + R | Resize with H/J/K/L and exit with Escape |
| Super + Ctrl + Tab | Cycle dwindle, master and scrolling |
| Super + S or Print | Save a region to `~/Pictures/Screenshots` |
| Super + Shift + S | Annotate a region with Satty |
| Super + Escape | Lock the session |
| Alt + S in Fish or tmux | Choose a project or session |
| Alt + Space in tmux | Enter the tmux prefix |

Hyprland uses Yazi in Kitty for portal file dialogs, with KDE as a fallback.
Plasma retains its KDE file chooser. Cliphist stores clipboard history locally.
The optional Words desktop view looks up the playing track's title and artist
on LRCLIB. No location is set in Folio.

## Configuration

- `folio.nix` installs the desktop, application configs and helpers. The
  pre-rendered palettes in `config/schemes` come from the source renderer's
  reference outputs in `tools/cli/internal/schemes/testdata`. The index uses
  the names, titles and modes from `theme/schemes.toml`.
- Run `scheme list`, `scheme next`, `scheme prev` or e.g. `scheme gruvbox`.
  The default is Mono. Only the `~/.config/dotfiles/current` symlink changes
  when selecting a palette, so the choice survives Home Manager activation.
- `config/bin/ws.py` uses fzf for the workspace picker. It reads
  `config/ws/config.toml`, scans `~/Projects` for Git repos and writes
  recent projects to `$XDG_STATE_HOME/ws/state.json` for Folio. New tmux
  sessions open Neovim and Yazi. Run `ws doctor` to check the environment.
- `fish.nix` keeps the Nix shell integrations and aliases. Fish uses the
  imported prompt and vi bindings. Starship remains installed.
- The source author's credentials, SSH agents, 1Password setup, development
  command wrappers, browser overrides and machine-specific system files are
  intentionally excluded. Git uses the existing identity.
