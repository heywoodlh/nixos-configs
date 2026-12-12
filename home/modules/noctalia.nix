{lib, ...}:
with lib; {
  options.heywoodlh.home.noctalia = {
    fingerprint = mkOption {
      default = false;
      description = ''
        Show fingerprint unlock on the Noctalia lock screen.
      '';
      type = types.bool;
    };
    batteryWidget = mkOption {
      default = false;
      description = ''
        Show the battery widget in the Noctalia bar.
      '';
      type = types.bool;
    };
    lockLabel = mkOption {
      default = "heywoodlh";
      description = ''
        Label shown under the Noctalia lock screen clock.
      '';
      type = types.str;
    };
  };
}
