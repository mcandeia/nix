# nix

Declarative macOS configuration using [nix-darwin](https://github.com/nix-darwin/nix-darwin) + [home-manager](https://github.com/nix-community/home-manager).

## What's included

**CLI tools (via Nix):** git, kubectl, kubectx, helm, go, python3, deno, node, typescript, rustup, awscli2, google-cloud-sdk, jq, wget, gh, hstr, fzf

**GUI apps (via Homebrew casks):** Claude, Cursor, Google Chrome, iTerm2, kdiff3, Lens, Postman, Zoom

**Shell (zsh):** autosuggestions, syntax highlighting, fzf integration, kubectl completion, custom k8s/git helper functions

**Git:** aliases, kdiff3 as merge/diff tool, global ignores

## First-time setup on a new Mac

### 1. Install Nix

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh
```

### 2. Install Homebrew

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### 3. Clone this repo

```bash
git clone https://github.com/mcandeia/nix.git ~/workspace/nix
```

### 4. Apply the configuration

```bash
nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/workspace/nix
```

### 5. Initialize Rust toolchain

```bash
rustup default stable
```

## Day-to-day usage

### Apply changes after editing any nix file

```bash
darwin-rebuild switch --flake ~/workspace/nix
```

### Update all packages to latest

```bash
nix flake update --flake ~/workspace/nix
darwin-rebuild switch --flake ~/workspace/nix
```

## Structure

```
flake.nix              # Entry point: nixpkgs, nix-darwin, home-manager inputs
hosts/default.nix      # System config: Homebrew casks, Touch ID sudo, shell
home/default.nix       # User packages: CLI tools
home/shell.nix         # Zsh: plugins, aliases, env vars, custom functions
home/git.nix           # Git: user info, aliases, merge tool, ignores
```
