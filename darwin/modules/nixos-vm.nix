{
  config,
  lib,
  pkgs,
  self,
  ...
}:
with lib; let
  cfg = config.heywoodlh.darwin.nixos-vm;

  launcher = pkgs.writeShellScript "nixos-vm" ''
    set -eu

    disk="''${NIXOS_VM_DISK:-''${XDG_DATA_HOME:-$HOME/.local/share}/nixos-vm/disk.qcow2}"
    if [ ! -e "$disk" ]; then
      set -- --disk-size ${toString cfg.diskSize} "$@"
    fi

    exec ${pkgs.nix}/bin/nix \
      --extra-experimental-features "nix-command flakes" \
      run --accept-flake-config "${self}#nixos" -- \
      --memory ${toString (cfg.memory * 1024)} --cores ${toString cfg.cores} --full-grab "$@"
  '';

  infoPlist = pkgs.writeText "Info.plist" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>CFBundleName</key>
      <string>${cfg.appName}</string>
      <key>CFBundleDisplayName</key>
      <string>${cfg.appName}</string>
      <key>CFBundleIdentifier</key>
      <string>io.heywoodlh.nixos-vm</string>
      <key>CFBundleExecutable</key>
      <string>nixos-vm</string>
      <key>CFBundlePackageType</key>
      <string>APPL</string>
      <key>CFBundleShortVersionString</key>
      <string>1.0</string>
      <key>LSMinimumSystemVersion</key>
      <string>11.0</string>
      <key>NSHighResolutionCapable</key>
      <true/>
    </dict>
    </plist>
  '';

  vmApp = pkgs.runCommand "nixos-vm-app" {} ''
    app="$out/Applications/${cfg.appName}.app"
    install -D -m0644 ${infoPlist} "$app/Contents/Info.plist"
    install -D -m0755 ${launcher} "$app/Contents/MacOS/nixos-vm"
  '';
in {
  options.heywoodlh.darwin.nixos-vm = {
    enable = mkOption {
      default = false;
      description = ''
        Enable the desktop NixOS VM launcher application.
      '';
      type = types.bool;
    };
    user = mkOption {
      default = config.heywoodlh.defaults.user.name;
      description = ''
        Which user gets the launcher application.
      '';
      type = types.str;
    };
    appName = mkOption {
      default = "NixOS VM";
      description = ''
        Name of the launcher application.
      '';
      type = types.str;
    };
    memory = mkOption {
      default = 4;
      description = ''
        Guest RAM in GiB (passed to the VM as `NIXOS_VM_MEMORY` in MiB).
      '';
      type = types.ints.positive;
    };
    cores = mkOption {
      default = 4;
      description = ''
        Guest vCPUs (passed to the VM as `NIXOS_VM_CORES`).
      '';
      type = types.ints.positive;
    };
    diskSize = mkOption {
      default = 40;
      description = ''
        Disk image size in GiB (passed to the VM as `NIXOS_VM_DISK_SIZE` when the image is first created).
      '';
      type = types.ints.positive;
    };
    linuxBuilder = mkOption {
      default = true;
      description = ''
        Enable the local `nix.linux-builder` VM so the guest can be built on this machine.
        Needed whenever the guest configuration is not in the binary cache.
      '';
      type = types.bool;
    };
    linuxBuilderMemory = mkOption {
      default = 6144;
      description = ''
        RAM in MiB for the `nix.linux-builder` VM, which stays resident while enabled.
        The default in nix-darwin is 3072, which is too small to build a guest closure without the OOM killer firing.
      '';
      type = types.ints.positive;
    };
    linuxBuilderCores = mkOption {
      default = 2;
      description = ''
        vCPUs for the `nix.linux-builder` VM; also sets the number of concurrent jobs it accepts.
      '';
      type = types.ints.positive;
    };
    linuxBuilderSwap = mkOption {
      default = 0;
      description = ''
        Extra swap file in MiB for the `nix.linux-builder` VM, in addition to zram.
        Zero disables it; zram already gives compressed swap worth roughly the guest's RAM.
      '';
      type = types.ints.unsigned;
    };
  };

  config = mkIf cfg.enable {
    nix.linux-builder = mkIf cfg.linuxBuilder {
      enable = true;
      config = {
        virtualisation.memorySize = mkForce cfg.linuxBuilderMemory;
        virtualisation.cores = mkForce cfg.linuxBuilderCores;
        # the builder profile turns on auto-allocate-uids, which zeroes nrBuildUsers;
        # derivations that fall back to build users then fail with
        # "the build users group 'nixbld' has no members"
        nix.nrBuildUsers = mkForce 8;
        # serial builds and compressed swap keep a small builder from being OOM killed
        nix.settings = {
          max-jobs = mkForce 1;
          cores = mkForce 1;
        };
        zramSwap = {
          enable = true;
          memoryPercent = 100;
        };
        swapDevices = mkOverride 5 (optional (cfg.linuxBuilderSwap > 0) {
          device = "/swapfile";
          size = cfg.linuxBuilderSwap;
        });
      };
    };

    home-manager.users = optionalAttrs (cfg.user != "") {
      "${cfg.user}" = {
        home.packages = [vmApp];
        targets.darwin.copyApps.enable = mkDefault true;
        # nix-darwin owns /etc/nix/machines; a user-level builders string loses the pinned builder host key
        nix.settings.builders = mkIf cfg.linuxBuilder (mkForce "@/etc/nix/machines");
      };
    };
  };
}
