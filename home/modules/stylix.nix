{
  config,
  pkgs,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.stylix;
in {
  options.heywoodlh.home.stylix = {
    enable = mkEnableOption "Stylix theming from home-manager";
    theme = mkOption {
      default = "catppuccin-macchiato";
      description = ''
        Stylix theme.
      '';
      type = types.str;
    };
  };

  config = mkIf cfg.enable {
    stylix = {
      enable = true;
      base16Scheme = "${pkgs.base16-schemes}/share/themes/${cfg.theme}.yaml";
      image = ../../assets/catppuccin-nix.png;
      polarity = "dark";
      fonts = {
        serif = {
          package = pkgs.dejavu_fonts;
          name = "DejaVu Serif";
        };
        sansSerif = {
          package = pkgs.dejavu_fonts;
          name = "DejaVu Sans";
        };
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
      };
      targets = {
        helix.enable = false;
        aerc.enable = false;
        librewolf.profileNames = ["home-manager"];
      };
    };

    programs.opencode = {
      tui = mkForce {};
      cli.theme = {
        name = "stylix";
        mode = "system";
      };
    };
  };
}
