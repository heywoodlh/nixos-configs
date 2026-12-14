{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.niri;
  username = config.heywoodlh.defaults.user.name;
in {
  options.heywoodlh.niri.enable = mkEnableOption "the Niri Wayland compositor";

  config = mkIf cfg.enable {
    programs.niri.enable = true;
    heywoodlh.defaults.keyring = mkDefault true;
    heywoodlh.desktop.enable = mkDefault true;
    hardware.brillo.enable = true;

    services.upower.enable = true;

    xdg.portal = {
      enable = true;
      extraPortals = [pkgs.xdg-desktop-portal-gnome];
      config.niri.default = ["gnome" "gtk"];
    };

    home-manager.users.${username} = {
      heywoodlh.home.niri.enable = true;
      heywoodlh.home.noctalia = {
        fingerprint = config.services.fprintd.enable;
        batteryWidget = config.heywoodlh.laptop;
        lockLabel = config.users.users.${username}.description;
      };
    };
  };
}
