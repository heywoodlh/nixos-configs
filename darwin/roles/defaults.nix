{
  pkgs,
  lib,
  ...
}:
with lib; {
  #package config
  nixpkgs.config.allowUnfree = true;
  # nix configuration
  nix = {
    settings = {
      trusted-users = [
        "@admin"
      ];
    };
  };

  system.activationScripts.chownLinuxBuilderKey = {
    enable = true;
    text = ''
      chown 501 /etc/nix/builder_ed25519 || true
    '';
  };

  programs.nix-index.enable = true;

  environment.shells = with pkgs; [
    bashInteractive
    freshfetch
    zsh
  ];

  # Add flake support
  nix.extraOptions = ''
    experimental-features = nix-command flakes
  '';

  # Use touch ID for sudo auth
  security.pam.services.sudo_local = {
    enable = true;
    touchIdAuth = true;
  };
}
