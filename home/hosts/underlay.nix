{pkgs, ...}: {
  imports = [
    ../linux.nix
  ];

  home = {
    username = "heywoodlh";
    homeDirectory = "/home/heywoodlh";
    stateVersion = "25.05";
  };

  heywoodlh.home = {
    onepassword.enable = true;
    niri = {
      enable = true;
      lockScreen = false;
      idleScreenOff = false;
    };
  };

  home.packages = [
    pkgs.firefox
    pkgs.nerd-fonts.jetbrains-mono
  ];
}
