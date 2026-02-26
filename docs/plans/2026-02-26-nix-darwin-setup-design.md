# Nix Darwin Setup - Design Document

**Date:** 2026-02-26
**Status:** Approved

## Overview

Declarative macOS configuration using nix-darwin + home-manager as a Nix flake. One repo, one command (`darwin-rebuild switch --flake .`) to set up a new Mac from scratch.

## Architecture

```
~/workspace/nix/
├── flake.nix              # Flake entry: inputs (nixpkgs, nix-darwin, home-manager) + outputs
├── flake.lock             # Pinned dependency versions
├── hosts/
│   └── default.nix        # nix-darwin: system shell, homebrew casks, macOS defaults
├── home/
│   ├── default.nix        # home-manager: package list, imports sub-modules
│   ├── shell.nix          # zsh: plugins, prompt, custom functions, aliases, env vars
│   └── git.nix            # git: user info, aliases, merge tool (kdiff3), global ignore
```

**How it works:**
1. `flake.nix` declares inputs and outputs a `darwinConfigurations` for the host
2. `hosts/default.nix` configures macOS system-level settings + Homebrew cask management
3. `home/default.nix` is the home-manager module that installs CLI tools and imports shell/git
4. `darwin-rebuild switch --flake .` applies everything

## Packages

### Nix packages (CLI tools via home-manager)

| Package | nixpkgs name |
|---------|-------------|
| Git | `git` |
| kubectl | `kubectl` |
| kubectx | `kubectx` |
| Go | `go` |
| Python 3 | `python3` |
| Deno | `deno` |
| Node.js | `nodejs` |
| TypeScript | `nodePackages.typescript` |
| Rust | `rustup` |
| AWS CLI | `awscli2` |
| GCP SDK | `google-cloud-sdk` |
| kdiff3 | `kdiff3` |
| jq | `jq` |
| wget | `wget` |
| gh (GitHub CLI) | `gh` |
| helm | `helm` |
| hstr | `hstr` |
| fzf | `fzf` |

### Homebrew casks (GUI apps via nix-darwin homebrew module)

| App | Cask name |
|-----|-----------|
| Claude | `claude` |
| Cursor | `cursor` |
| Google Chrome | `google-chrome` |
| Lens | `lens` |
| Postman | `postman` |
| Zoom | `zoom` |
| iTerm2 | `iterm2` |

## Shell Configuration (zsh)

**Plugins (Nix-native, no oh-my-zsh):**
- zsh-autosuggestions
- zsh-syntax-highlighting
- fzf integration (Ctrl+R history search)
- kubectl completion

**Custom functions to keep:**
- `flushdns` — flush DNS cache
- `take_heap_snapshot` / `watch_heap` — k8s heap debugging
- `script` — run deno scripts from ~/workspace/scripts/
- `pod_ssh` / `pod_inspect` / `running_pods` — k8s helpers
- `rename_branch` / `create_branch` — git branch helpers
- `tidy_all` — recursive go mod tidy

**Aliases:**
- `k=kubectl`, `s='deno task start'`, `hh=hstr`
- `cd_workspace='cd ~/workspace'`
- `claude=~/.local/bin/claude`

**Environment variables:**
- `GOPATH=$HOME/go`
- `DENO_V8_FLAGS=--max-old-space-size=16384`
- `AWS_DEFAULT_PROFILE=default`, `AWS_PROFILE=default`
- `HSTR_CONFIG=hicolor`
- PATH managed by Nix (no manual PATH entries)

**Dropped:**
- All .NET/NUnit/FAKE functions
- All AWS Lambda tooling (publish, swap, addEventSource, etc.)
- Docker legacy helpers
- Fiddler, Wasmer, acme.sh integrations
- nvm, bun setup (Nix manages Node)
- Bash completion functions for removed tools

## Git Configuration

**User:**
- `user.name` = "Marcos Candeia"
- `user.email` = "marrcooos@gmail.com"

**Core:**
- `core.editor` = "vim"
- `color.ui` = true
- `branch.autosetuprebase` = "always"

**Aliases:**
- `head = rev-parse HEAD`
- `ci = commit -s -n`
- `di = diff --color-words`
- `st = status`
- `addremove = add -A`
- `revert = checkout`
- `revertall = "!f() { git clean -df; git checkout -- .; }; f"`
- `rmst = "!f() { git status --porcelain | sed s/^...// |xargs rm -rf; }; f"`
- `glog = log --graph --all`
- `sync = !git tag -l | xargs git tag -d && git fetch -t`
- `preparepr`, `updatepr`, `openpr`
- `ll`, `ld`, `la`, `lt`
- `in`, `incoming`, `out`

**Merge/Diff tool:** kdiff3

**Global ignore:** `**/.claude/settings.local.json`

## Bootstrap (New Mac)

1. Install Nix: `curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh`
2. Clone repo: `git clone <repo-url> ~/workspace/nix`
3. Apply: `darwin-rebuild switch --flake ~/workspace/nix`
4. One-time: `rustup default stable`

## Day-to-day

- Add/remove packages: edit nix files, run `darwin-rebuild switch --flake ~/workspace/nix`
- Update all: `nix flake update && darwin-rebuild switch --flake ~/workspace/nix`

## Decisions

- **Nix-native zsh** over oh-my-zsh — fully declarative, no external dependency
- **rustup via Nix** — Nix installs rustup, rustup manages toolchains
- **nix-darwin homebrew module** — declaratively manages GUI app casks
- **Flakes** — reproducible, pinned inputs
- **nixpkgs unstable** — latest package versions
