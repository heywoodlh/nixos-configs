{ config, pkgs, lib, ... }:

with lib;
with lib.types;

let
  cfg = config.heywoodlh.nixos.tor;
in {
  options.heywoodlh.nixos.tor = {
    enable = mkOption {
      default = false;
      description = "Enable heywoodlh Tor client configuration.";
      type = bool;
    };
    entryNodes = mkOption {
      default = "{US} StrictNodes 1";
      description = "Entry node countries. Set to US for speed (but less privacy).";
      type = str;
    };
    exitNodes = mkOption {
      default = "{US} StrictNodes 1";
      description = "Exit node countries. Set to US for speed (but less privacy).";
      type = str;
    };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = lib.optionals (pkgs.stdenv.hostPlatform.isx86_64) [
      pkgs.tor-browser
    ];
    services.tor = {
      enable = true;
      torsocks.enable = true;
      client.enable = true;
      settings = {
        EntryNodes = cfg.entryNodes;
        ExitNodes = cfg.exitNodes;
      };
    };
  };
}
