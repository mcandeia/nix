# Nix Darwin Setup - Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Create a fully declarative macOS configuration using nix-darwin + home-manager that can set up a new Mac with one command.

**Architecture:** A single Nix flake with nix-darwin for system-level config (Homebrew casks, system shells) and home-manager (as a nix-darwin module) for user-level config (CLI packages, zsh, git). All files live in `~/workspace/nix/`.

**Tech Stack:** Nix flakes, nix-darwin, home-manager, zsh

---

### Task 1: Create flake.nix

**Files:**
- Create: `flake.nix`

**Step 1: Write flake.nix**

```nix
{
  description = "Marcos's macOS system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, home-manager, ... }: {
    darwinConfigurations."Marcoss-MacBook-Pro" = nix-darwin.lib.darwinSystem {
      system = "aarch64-darwin";
      modules = [
        ./hosts/default.nix
        home-manager.darwinModules.home-manager
        {
          nixpkgs.config.allowUnfree = true;
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.marcoscandeia = import ./home/default.nix;
        }
      ];
    };
  };
}
```

**Step 2: Verify flake parses**

Run: `nix flake check --no-build 2>&1 | head -20`
Expected: May show warnings but no syntax errors. Full check will fail until we create the other files.

**Step 3: Commit**

```bash
git add flake.nix
git commit -m "feat: add flake.nix with nix-darwin + home-manager inputs"
```

---

### Task 2: Create hosts/default.nix (nix-darwin system config)

**Files:**
- Create: `hosts/default.nix`

**Step 1: Write hosts/default.nix**

```nix
{ pkgs, ... }:

{
  # System-level packages available to all users
  environment.systemPackages = [
    pkgs.vim
  ];

  # Allow Touch ID for sudo
  security.pam.services.sudo_local.touchIdAuth = true;

  # Homebrew cask management
  homebrew = {
    enable = true;

    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "zap";
    };

    casks = [
      "claude"
      "cursor"
      "google-chrome"
      "iterm2"
      "lens"
      "postman"
      "zoom"
    ];
  };

  # Set zsh as default shell
  programs.zsh.enable = true;

  # Declare user
  users.users.marcoscandeia = {
    name = "marcoscandeia";
    home = "/Users/marcoscandeia";
  };

  # Required nix-darwin settings
  system.stateVersion = 5;

  # Let the Determinate Nix installer manage nix itself
  nix.enable = false;
}
```

**Step 2: Commit**

```bash
git add hosts/default.nix
git commit -m "feat: add nix-darwin host config with homebrew casks"
```

---

### Task 3: Create home/default.nix (home-manager packages)

**Files:**
- Create: `home/default.nix`

**Step 1: Write home/default.nix**

```nix
{ pkgs, ... }:

{
  imports = [
    ./shell.nix
    ./git.nix
  ];

  home.username = "marcoscandeia";
  home.homeDirectory = "/Users/marcoscandeia";
  home.stateVersion = "24.11";

  # CLI tools
  home.packages = with pkgs; [
    # Kubernetes
    kubectl
    kubectx
    kubernetes-helm

    # Languages & runtimes
    go
    python3
    deno
    nodejs
    nodePackages.typescript
    rustup

    # Cloud CLIs
    awscli2
    google-cloud-sdk

    # Utilities
    jq
    wget
    gh
    hstr
    fzf
    kdiff3
  ];

  # Let home-manager manage itself
  programs.home-manager.enable = true;
}
```

**Step 2: Commit**

```bash
git add home/default.nix
git commit -m "feat: add home-manager config with CLI packages"
```

---

### Task 4: Create home/shell.nix (zsh configuration)

**Files:**
- Create: `home/shell.nix`

**Step 1: Write home/shell.nix**

```nix
{ pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      k = "kubectl";
      s = "deno task start";
      hh = "hstr";
      cd_workspace = "cd ~/workspace";
    };

    sessionVariables = {
      GOPATH = "$HOME/go";
      DENO_V8_FLAGS = "--max-old-space-size=16384";
      AWS_DEFAULT_PROFILE = "default";
      AWS_PROFILE = "default";
      HSTR_CONFIG = "hicolor";
    };

    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      ignoreAllDups = true;
      share = true;
    };

    initExtra = ''
      # fzf integration
      eval "$(fzf --zsh)"

      # hstr Ctrl+R binding
      bindkey -s "\C-r" "\C-a hstr -- \C-j"

      # kubectl completion
      source <(kubectl completion zsh)

      # --- Custom functions ---

      flushdns() {
        sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
      }

      take_heap_snapshot() {
        kubectl port-forward $1 9229:9229 -n deco-mcp-mesh &
        sleep 2
        curl -X POST http://localhost:9229/heap-snapshot -o "heap-snapshot-$(date +%Y%m%d-%H%M%S).heapsnapshot"
        kill %1
      }

      watch_heap() {
        local pod=$1
        local threshold=''${2:-400}

        if [[ -z "$pod" ]]; then
          echo "Usage: watch_heap <pod-name> [threshold-in-Mi]"
          return 1
        fi

        echo "Watching pod $pod for memory > ''${threshold}Mi (Ctrl+C to stop)..."

        while true; do
          local mem=$(kubectl top pod $pod -n deco-mcp-mesh --no-headers 2>/dev/null | awk '{print $3}')

          if [[ -n "$mem" ]]; then
            local value=$(echo "$mem" | sed 's/[^0-9]//g')
            local unit=$(echo "$mem" | sed 's/[0-9]//g')

            if [[ "$unit" == "Gi" ]]; then
              value=$((value * 1024))
            fi

            echo -ne "\rMemory: ''${mem}    "

            if [[ $value -gt $threshold ]]; then
              echo -e "\nMemory threshold exceeded (''${mem} > ''${threshold}Mi)! Taking heap snapshot..."
              take_heap_snapshot $pod
              return 0
            fi
          fi

          sleep 0.1
        done
      }

      script() {
        SCRIPT=$1
        shift
        deno run -A --env ~/workspace/scripts/$SCRIPT.ts $@
      }

      pod_ssh() {
        kubectl exec $1 --container $2 -n $3 --stdin --tty -- /bin/bash
      }

      pod_inspect() {
        kubectl port-forward -n $1 $2 9229:9229
      }

      running_pods() {
        if ! command -v kubectl &> /dev/null; then
          echo "kubectl not found."
          return 1
        fi

        kubectl get pods --all-namespaces --field-selector=status.phase=Running \
          -o custom-columns='NAMESPACE:.metadata.namespace' \
          | tail -n +2 \
          | sort | uniq -c | sort -nr | awk '{print "Namespace: " $2 " | Running Pods: " $1}'
      }

      rename_branch() {
        old=$(git rev-parse --abbrev-ref HEAD)
        new=$1
        git branch -m $new
        git push origin -u $new
        git push origin --delete $old
      }

      create_branch() {
        if [ ! -z "$2" ]; then
          git checkout $2
        fi
        git branch $1
        git checkout $1
        git push --set-upstream origin $1
      }

      tidy_all() {
        for f in $(find . -name go.mod); do
          (cd $(dirname $f); go mod tidy)
        done
      }
    '';
  };
}
```

**Step 2: Commit**

```bash
git add home/shell.nix
git commit -m "feat: add zsh config with plugins, aliases, and custom functions"
```

---

### Task 5: Create home/git.nix (git configuration)

**Files:**
- Create: `home/git.nix`

**Step 1: Write home/git.nix**

```nix
{ ... }:

{
  programs.git = {
    enable = true;

    userName = "Marcos Candeia";
    userEmail = "marrcooos@gmail.com";

    aliases = {
      head = "rev-parse HEAD";
      ci = "commit -s -n";
      di = "diff --color-words";
      st = "status";
      addremove = "add -A";
      revert = "checkout";
      revertall = "!f() { git clean -df; git checkout -- .; }; f";
      rmst = "!f() { git status --porcelain | sed s/^...// |xargs rm -rf; }; f";
      glog = "log --graph --all";
      sync = "!git tag -l | xargs git tag -d && git fetch -t";
      preparepr = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git checkout master; git fetch && git rebase; git checkout \"$BRANCH\";git rebase master; }; f";
      updatepr = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git push -f origin \"$BRANCH\":\"$BRANCH\";}; f";
      openpr = "!f() { ORG=$(git remote get-url origin | cut -d \":\" -f2 | cut -d \"/\" -f1);BRANCH=$(git rev-parse --abbrev-ref HEAD); REPO=$(git ls-remote --get-url |cut -d / -f2) ;git push -f origin \"$BRANCH\":\"$BRANCH\"; echo -e \"https://github.com/$ORG/$REPO/compare/$BRANCH?expand=1\";}; f";
      ll = "log --pretty=format:\"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]\" --decorate --numstat";
      ld = "log --pretty=format:\"%C(yellow)%h\\ %ad%Cred%d\\ %Creset%s%Cblue\\ [%cn]\" --decorate --date=relative";
      la = "!git config -l | grep alias | cut -c 7-";
      lt = "describe --tags --abbrev=0";
      "in" = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git log ..origin/\"$BRANCH\"; }; f";
      incoming = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git log ..origin/\"$BRANCH\"; }; f";
      out = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git whatchanged origin/\"$BRANCH\"..; }; f";
    };

    ignores = [
      "**/.claude/settings.local.json"
      ".DS_Store"
    ];

    extraConfig = {
      color.ui = true;
      color.status = "auto";
      color.branch = "auto";
      branch.autosetuprebase = "always";
      core.editor = "vim";
      merge.tool = "kdiff3";
      diff.tool = "kdiff3";
    };
  };
}
```

**Step 2: Commit**

```bash
git add home/git.nix
git commit -m "feat: add git config with aliases, kdiff3, and global ignore"
```

---

### Task 6: Initialize git repo and verify build

**Step 1: Initialize git repo**

Run: `cd ~/workspace/nix && git init`

**Step 2: Create .gitignore**

```
result
result-*
.direnv/
```

**Step 3: Make initial commit with all files**

```bash
git add .
git commit -m "feat: initial nix-darwin + home-manager configuration"
```

**Step 4: Verify the flake evaluates**

Run: `nix flake show 2>&1`
Expected: Shows the darwinConfigurations output without errors.

**Step 5: Build (dry run)**

Run: `darwin-rebuild build --flake . 2>&1 | tail -20`
Expected: Builds successfully, outputs a store path.

---

### Task 7: Apply configuration

**Step 1: Apply the config**

Run: `darwin-rebuild switch --flake ~/workspace/nix`
Expected: Activates the new configuration. May prompt for sudo password (for Homebrew cask management).

**Step 2: Verify packages are available**

Run: `which kubectl && which kubectx && which go && which deno && which node && which rustup && which aws && which gcloud && which jq && which gh && which fzf`
Expected: All paths point to nix store or nix profile locations.

**Step 3: Initialize Rust toolchain**

Run: `rustup default stable`
Expected: Downloads and installs the stable Rust toolchain.

**Step 4: Open a new shell and verify zsh config**

Run: `zsh -l -c 'alias k; echo $GOPATH; type flushdns'`
Expected: Shows `k=kubectl`, `$HOME/go`, and confirms `flushdns` is a function.

**Step 5: Verify git config**

Run: `git config --global user.name && git config --global merge.tool && git config --global alias.ci`
Expected: "Marcos Candeia", "kdiff3", "commit -s -n"

**Step 6: Commit flake.lock**

```bash
cd ~/workspace/nix
git add flake.lock
git commit -m "chore: add flake.lock with pinned dependencies"
```
