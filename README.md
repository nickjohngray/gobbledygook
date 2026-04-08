# gobbledygook

Dev setup helpers and workflow tools. One repo, one install script.

## What's included

### 1. Per-tab terminal history (WebStorm + zsh)

Each terminal tab in WebStorm gets its own isolated command history. No cross-tab contamination.

**How it works:**
- Each tab automatically gets a session-isolated history file
- Name a tab with `tab dev` for persistent history that survives restarts
- Global history is kept as backup — search it with `histall`
- Arrow keys do prefix-based history search (type `npm` then ↑ to find `npm` commands)

### 2. Copilot Yes-Man (Hammerspoon auto-clicker)

Automatically clicks **Add**, **Keep All**, and **Continue** buttons in WebStorm's Copilot agent panel so you don't have to babysit long sessions.

**How it works:**
- Polls WebStorm's accessibility tree every 3 seconds
- Clicks buttons in priority order: Add → Keep All → Continue
- Continue has an 8-second cooldown to avoid spamming
- Works across multiple WebStorm windows/projects simultaneously

**Hotkeys:**
| Key | Action |
|---|---|
| `Ctrl+Opt+Cmd+D` | Toggle auto-clicker on/off |
| `Ctrl+Opt+Cmd+B` | Dump all buttons to Hammerspoon console (debug) |

**Requires:** [Hammerspoon](https://www.hammerspoon.org/) — `brew install --cask hammerspoon`

## Prerequisites

- macOS
- zsh (default on modern macOS)
- WebStorm (or any JetBrains IDE with built-in terminal)
- [Hammerspoon](https://www.hammerspoon.org/) for Copilot Yes-Man (`brew install --cask hammerspoon`)

## Install

```sh
git clone https://github.com/<you>/gobbledygook.git ~/WebstormProjects/gobbledygook
cd ~/WebstormProjects/gobbledygook
./install.sh
```

Safe to re-run. The installer:
1. Backs up `~/.zshrc` before touching it
2. Removes any old inline history config
3. Adds a single `source` line pointing at this repo
4. Creates history directories if missing
5. Symlinks `~/.hammerspoon/init.lua` → this repo's Hammerspoon config
6. Reloads Hammerspoon if running

## Usage

| Command | What it does |
|---|---|
| `tab dev` | Name the current tab "dev" — history persists across restarts |
| `tab mongo` | Name it "mongo" — completely separate history |
| `tab` | Show current tab name and history file |
| `tabs` | List all named tab histories |
| `histall` | Show last 30 commands from global history |
| `histall docker` | Search global history for "docker" |

### Workflow

1. Open WebStorm
2. Open a terminal tab, type `tab dev` — done, that tab is "dev" forever
3. Open another tab, type `tab mongo` — separate history
4. Close WebStorm, reopen, type `tab dev` in the first tab — your history is back

## Uninstall

```sh
cd ~/WebstormProjects/gobbledygook
./uninstall.sh
```

This removes the `source` line from `~/.zshrc`. Your history files are kept — delete them manually if you want:

```sh
rm -rf ~/.zsh_tab_histories ~/.zsh_session_histories
```

## Adding more helpers

This repo is designed to grow. Drop new modules into folders:

```
gobbledygook/
├── install.sh
├── uninstall.sh
├── zsh/                  ← shell config modules
│   └── webstorm-tab-history.zsh
├── hammerspoon/          ← Hammerspoon modules
│   ├── init.lua          ← symlinked to ~/.hammerspoon/init.lua
│   └── copilot-yesman.lua
├── scripts/              ← future: utility scripts
├── docker/               ← future: docker helpers
└── git/                  ← future: git aliases/hooks
```

Extend `install.sh` to wire up new modules as needed.

## License

Do whatever you want with this.

