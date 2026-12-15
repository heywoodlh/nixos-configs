{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../linux.nix
    ../desktop.nix
    ../linux/desktop.nix
  ];

  home = {
    username = "heywoodlh";
    homeDirectory = "/home/heywoodlh";
    stateVersion = lib.mkForce "26.11";
  };

  heywoodlh.home = {
    onepassword.enable = true;
    gnome = true;
    llm.enable = true;
    umbriel.enable = true;
  };

  home.packages = [pkgs.nerd-fonts.jetbrains-mono];
}
