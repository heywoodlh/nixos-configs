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
      url = "https://files.heywoodlh.io/misc/Underlay.dmg";
      hash = "918d18c4ed9ffbd7c8f0b1e801e9db76ea3ff7a58fd380bfe9769fd87bf40b9e";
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
