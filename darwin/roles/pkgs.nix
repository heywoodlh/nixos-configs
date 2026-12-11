{pkgs, ...}: let
  darwinRebuildWrapper = pkgs.writeShellScript "darwin-rebuild-wrapper" ''
    if [[ -d $HOME/opt/nixos-configs ]]
    then
      target="$HOME/opt/nixos-configs"
    else
      target="git+https://tangled.org/heywoodlh.io/nixos-configs"
    fi
    /usr/bin/sudo darwin-rebuild $1 --flake "$target#$(hostname)" ''${@:2}
  '';
  myDarwinSwitch = pkgs.writeShellScriptBin "darwin-switch" ''
    ${darwinRebuildWrapper} switch $@
  '';
  myDarwinBoot = pkgs.writeShellScriptBin "darwin-boot" ''
    ${darwinRebuildWrapper} boot $@
  '';
  myDarwinBuild = pkgs.writeShellScriptBin "darwin-build" ''
    ${darwinRebuildWrapper} build $@
  '';
in {
  #nix packages
  environment.systemPackages = with pkgs; [
    myDarwinSwitch
    myDarwinBoot
    myDarwinBuild
    tailscale
  ];

  cart.applications = [
    {
      url = "https://github.com/seg6/underlay/releases/download/v0.1.4/Underlay.dmg";
      hash = "1fc6a096fb5a345ea682b13f4f9a2398f682ee2eb08ade95c44e3efa7dfe156b";
    }
  ];

  #homebrew packages
  homebrew = {
    brews = [
      "bash"
      "choose-gui"
      "cliclick"
      "mas"
      "mosh"
      "newsboat"
      "pinentry-mac"
      "spice-gtk"
      "watch"
      "zsh"
    ];
    extraConfig = ''
      cask_args appdir: "~/Applications"
    '';
    onActivation.extraEnv = {
      HOMEBREW_NO_UPGRADE_QUIT_CASKS = "1";
    };
    taps = [
      {
        name = "amar1729/formulae";
        trusted = true;
      }
      {
        name = "colindean/fonts-nonfree";
        trusted = true;
      }
      {
        name = "kidonng/malt";
        trusted = true;
      }
      {
        name = "aaronraimist/homebrew-tap";
        trusted = true;
      }
      {
        name = "aaronraimist/tap";
        trusted = true;
      }
    ];
    casks = [
      "1password"
      "blockblock"
      "cursorcerer"
      "font-jetbrains-mono-nerd-font"
      "font-microsoft-office"
      "ghostty@tip"
      "helium-browser"
      "hiddenbar"
      "iterm2"
      "unsloth"
      "knockknock"
      "librewolf"
      "lulu"
      "microsoft-powerpoint"
      "moonlight"
      "oversight"
      "proton-drive"
      "remoteviewer"
      "rustdesk"
      "shortcat"
      "soduto"
      "spotify-soloist"
      "tailscale-app"
    ];
    masApps = {
      "Meshtastic" = 1586432531;
      "Pages" = 361309726;
      "Numbers" = 361304891;
    };
  };
}
