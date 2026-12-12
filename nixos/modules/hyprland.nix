{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.hyprland;
  username = config.heywoodlh.defaults.user.name;
in {
  options.heywoodlh.hyprland = mkOption {
    default = false;
    description = ''
      Enable heywoodlh hyprland configuration.
    '';
    type = types.bool;
  };

  config = mkIf cfg {
    nix.settings = {
      sandbox = true;
      substituters = [
        "https://hyprland.cachix.org"
      ];
      trusted-public-keys = [
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      ];
    };

    # Enable hyprland
    programs.hyprland = {
      enable = true;
      xwayland.enable = true;
      withUWSM = false;
    };
    programs.uwsm.enable = false;
    hardware.brillo.enable = true;
    environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";

    services.upower.enable = true;
    heywoodlh.desktop.enable = mkDefault true;

    home-manager.users.${username} = {
      heywoodlh.home.hyprland = true;
      wayland.windowManager.hyprland = {
        extraConfig = ''
          hl.env("NIXOS_OZONE_WL", "1")
        '';
        systemd.enable = false;
      };
      heywoodlh.home.noctalia = {
        fingerprint = config.services.fprintd.enable;
        batteryWidget = config.heywoodlh.laptop;
        lockLabel = config.users.users.${username}.description;
      };
    };
  };
}
