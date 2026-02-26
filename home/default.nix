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
