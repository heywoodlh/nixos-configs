{
  config,
  lib,
  options,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.umbriel;
  username = config.heywoodlh.defaults.user.name;
in {
  options.heywoodlh.umbriel.enable = mkEnableOption "the Umbriel Wayland compositor";

  config = mkIf cfg.enable (mkMerge [
    # Hosts built from a different nixpkgs (e.g. steam-deck) may not carry the module.
    (optionalAttrs (options ? programs.umbriel) {
      programs.umbriel.enable = true;
    })

    {
      programs.dconf.enable = mkDefault true;
      services.graphical-desktop.enable = mkDefault true;
      security.polkit.enable = mkDefault true;
      heywoodlh.defaults.keyring = mkDefault true;
      heywoodlh.desktop.enable = mkDefault true;
      hardware.brillo.enable = true;

      services.upower.enable = true;

      xdg.portal = {
        enable = true;
        extraPortals = [pkgs.xdg-desktop-portal-gnome];
        config.umbriel = {
          default = ["umbriel" "gtk"];
          "org.freedesktop.impl.portal.Secret" = ["gnome-keyring"];
        };
      };

      home-manager.users.${username} = {
        heywoodlh.home.umbriel.enable = true;
        heywoodlh.home.noctalia = {
          fingerprint = config.services.fprintd.enable;
          batteryWidget = config.heywoodlh.laptop;
          lockLabel = config.users.users.${username}.description;
        };
      };
    }
  ]);
}
