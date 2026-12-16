{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.home.onepassword;
  op-setup = pkgs.writeShellScriptBin "op-setup" ''
    ${pkgs._1password-cli}/bin/op account add
  '';
  stdenv = pkgs.stdenv;
in {
  options = {
    heywoodlh.home.onepassword = {
      enable = mkOption {
        default = false;
        description = ''
          Enable heywoodlh 1password GUI configuration.
        '';
        type = bool;
      };
      gpu = mkOption {
        default = true;
        description = ''
          Enable GPU acceleration for 1Password GUI.
        '';
        type = bool;
      };
      extraArgs = mkOption {
        default = "";
        description = ''
          Extra arguments to pass 1Password GUI executable.
        '';
        type = str;
      };
      package = mkOption {
        default = pkgs._1password-gui;
        description = ''
          1Password GUI package to use.
        '';
        type = package;
      };
      wrapper = mkOption {
        default = pkgs.writeShellScriptBin "1password-gui-wrapper" ''
          ${cfg.package}/bin/1password ${cfg.extraArgs} $@
        '';
        description = ''
          1Password GUI wrapper to reference throughout heywoodlh configurations.
        '';
        type = package;
      };
    };
  };

  config = mkIf cfg.enable {
    heywoodlh.home.onepassword.extraArgs = optionalString (cfg.gpu == false && stdenv.hostPlatform.isLinux) "--disable-gpu";
    home.packages =
      [
        op-setup
      ]
      ++ optionals (stdenv.hostPlatform.isLinux) [
        cfg.wrapper
      ];
    home.file.".librewolf/native-messaging-hosts/com.1password.1password.json" = mkIf stdenv.hostPlatform.isLinux {
      text = builtins.toJSON {
        name = "com.1password.1password";
        description = "1Password BrowserSupport";
        path = "${cfg.package}/share/1password/1Password-BrowserSupport";
        type = "stdio";
        allowed_extensions = [
          "{0a75d802-9aed-41e7-8daa-24c067386e82}"
          "{25fc87fa-4d31-4fee-b5c1-c32a7844c063}"
          "{d634138d-c276-4fc8-924b-40a0ea21d284}"
        ];
      };
    };
  };
}
