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
      "kdiff3"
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
  system.primaryUser = "marcoscandeia";
  system.stateVersion = 5;

  # Let the Determinate Nix installer manage nix itself
  nix.enable = false;
}
