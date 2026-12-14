{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.apple-silicon;
  username = config.heywoodlh.defaults.user.name;
  steamType = submodule {
    options = {
      enable = mkOption {
        default = true;
        description = ''
          Enable Steam for Asahi.
        '';
        type = bool;
      };
      user = mkOption {
        default = "heywoodlh";
        description = ''
          User for Steam configuration.
        '';
        type = str;
      };
      memory = mkOption {
        default = 0;
        description = ''
          Memory allowed for Steam. Set to 6144 for 8GB machines.
        '';
        type = int;
      };
    };
  };
in {
  options.heywoodlh.apple-silicon = {
    enable = mkOption {
      default = false;
      description = ''
        Enable heywoodlh apple-silicon configuration.
      '';
      type = types.bool;
    };
    gravity = mkOption {
      default = {};
      description = ''
        Gravity Linux configuration for M4-class Apple Silicon. Gravity replaces
        the Asahi kernel and boot chain, so the Asahi-only settings below are
        skipped when it is enabled.
      '';
      type = submodule {
        options = {
          enable = mkOption {
            default = false;
            description = ''
              Boot the Gravity Linux kernel through m1n1 instead of Asahi U-Boot.
            '';
            type = bool;
          };
          bootArgs = mkOption {
            default = "";
            description = ''
              Extra kernel arguments appended to `boot.kernelParams` and written
              as `chosen.bootargs` into the m1n1 payload.
            '';
            type = str;
          };
          useGravityMesa = mkOption {
            default = true;
            description = ''
              Replace Mesa with Gravity's M4 AGX fork.
            '';
            type = bool;
          };
          extractPeripheralFirmware = mkOption {
            default = true;
            description = ''
              Copy the installer-provided vendor firmware off the ESP in the initrd.
            '';
            type = bool;
          };
        };
      };
    };
    cachefile = mkOption {
      default = "";
      description = ''
        Asahi Linux cache file name in `/boot`.
      '';
    };
    firmwarefile = mkOption {
      default = "firmware.cpio";
      description = ''
        Asahi Linux peripheral firmware file name in `/boot`.
      '';
    };
    hash = let
      hashType = submodule {
        options = {
          cache = mkOption {
            description = ''
              Hash for kernel cache.
              Retrieve with `nix hash convert --hash-algo sha256 $(nix-prefetch-url file:///boot/asahi/<cachefile>)`.
            '';
            default = "";
            type = str;
          };
          firmware = mkOption {
            description = ''
              Hash for firmware file.
              Retrieve with `nix hash convert --hash-algo sha256 $(nix-prefetch-url file:///boot/vendorfw/firmware.cpio)`.
            '';
            default = "";
            type = str;
          };
        };
      };
    in
      mkOption {
        default = {};
        description = "Hashes for firmware files.";
        type = hashType;
      };
    steam = mkOption {
      description = "Enable Asahi Steam configuration.";
      type = steamType;
    };
  };

  config = mkIf (cfg.enable) (mkMerge [
    {
      home-manager.users.${username} = {
        heywoodlh.home.onepassword.gpu = false;
      };
    }
    (mkIf cfg.gravity.enable {
      hardware.asahi.enable = false;
      hardware.gravity = {
        enable = true;
        inherit (cfg.gravity) bootArgs extractPeripheralFirmware;
        # Gravity's own Mesa override recurses; this module applies it instead.
        useGravityMesa = false;
      };
      boot.loader.systemd-boot.enable = mkDefault true;
      nixpkgs.overlays = optional cfg.gravity.useGravityMesa (
        _final: prev: {
          mesa = prev.callPackage "${inputs.nixos-apple-silicon}/apple-silicon-support/packages/mesa-gravity" {inherit (prev) mesa;};
        }
      );
    })
    (mkIf (!cfg.gravity.enable) {
      kyle.appleSilicon = {
        enable = true;
        kernelcache = {
          name = cfg.cachefile;
          hash = cfg.hash.cache;
        };
        peripheralFirmware = {
          name = cfg.firmwarefile;
          hash = cfg.hash.firmware;
        };
      };

      environment.systemPackages = let
        reboot-macos = pkgs.writeShellScriptBin "reboot-macos" ''
          sudo ${pkgs.asahi-bless}/bin/asahi-bless --next --set-boot 1 -y && sudo reboot
        '';
      in
        with pkgs; [
          asahi-bless
          reboot-macos
        ];

      programs.steam-asahi = mkIf cfg.steam.enable {
        enable = true;
        memoryMiB = mkIf (cfg.steam.memory != 0) cfg.steam.memory;
      };
      # steam-asahi muvm is rootless, but needs /dev/kvm access.
      users.users."${cfg.steam.user}".extraGroups = optionals (cfg.steam.enable) ["kvm"];

      boot = mkIf (cfg.steam.enable) {
        kernelParams = [
          "zswap.enabled=1"
          "zswap.compressor=zstd"
          "zswap.zpool=zsmalloc"
          "zswap.max_pool_percent=20"
        ];
        kernel.sysctl = {
          "vm.swappiness" = 100;
          "vm.page-cluster" = 0;
          "vm.watermark_scale_factor" = 125;
          "vm.max_map_count" = 1048576;
        };
      };
    })
  ]);
}
