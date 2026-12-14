{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.desktop;
  username = config.heywoodlh.defaults.user.name;
in {
  options.heywoodlh.desktop.enable = mkEnableOption "common desktop system services";

  config = mkIf cfg.enable {
    services.tailscale.extraSetFlags = ["--operator=${username}"];
  };
}
