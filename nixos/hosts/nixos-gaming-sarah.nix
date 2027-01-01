{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
with lib; let
  aveyond = pkgs.writeShellScriptBin "aveyond.sh" ''
    set -euo pipefail
    export WINEPREFIX="$HOME/.wine"
    if ! ${pkgs.umu-launcher}/bin/umu-run winetricks list-installed | ${pkgs.gnugrep}/bin/grep -qx directmusic; then
      ${pkgs.umu-launcher}/bin/umu-run winetricks -q directmusic
    fi

    if ! ${pkgs.umu-launcher}/bin/umu-run winetricks list-installed | ${pkgs.gnugrep}/bin/grep -qx gmdls; then
      ${pkgs.umu-launcher}/bin/umu-run winetricks -q gmdls
    fi

    export WINEDLLOVERRIDES="quartz=d''${WINEDLLOVERRIDES:+;''${WINEDLLOVERRIDES}}"
    ${pkgs.umu-launcher}/bin/umu-run /home/heywoodlh/.wine/drive_c/Program\ Files\ \(x86\)/Aveyond/Game.exe
  '';
  aveyond-eans-quest = pkgs.writeShellScriptBin "aveyond-eans-quest.sh" ''
    ${pkgs.umu-launcher}/bin/umu-run /home/heywoodlh/.wine/drive_c/Program\ Files\ \(x86\)/Aveyond\ 2\ -\ Ean\'s\ Quest/Aveyond\ 2.exe
  '';
in {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = ["ahci" "xhci_pci" "vmd" "usbhid" "usb_storage" "sd_mod" "sr_mod"];
  boot.initrd.kernelModules = [];
  boot.kernelModules = ["kvm-intel"];
  boot.extraModulePackages = [];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/d971d77c-33ac-469b-a481-6b187454efbd";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/ED47-8DFE";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  swapDevices = [
    {
      device = "/swap";
      size = 16 * 1024;
    }
  ];

  networking.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  heywoodlh.nixos = {
    lancacheDns = {
      enable = true;
      ignoreDhcpDns = true;
    };
    tor.enable = mkForce false;
    gaming = {
      enable = true;
      console = true;
      soloist = true;
    };
    libvirtd.enable = false;
    cachyos-kernel.kernel = mkForce "linuxPackages-cachyos-bore-x86_64-v4";
    # Machine-specific sunshine configuration
    sunshine = {
      dynamic = true;
      extraConfig = {
        sunshine_name = "sarah-linux";
        capture = "kms";
        output_name = "HDMI-A-1";
        encoder = "nvenc";
        nvenc_preset = 1;
        nvenc_twopass = "disabled";
        csrf_allowed_origins = "https://nixos-gaming-sarah.barn-banana.ts.net:47990,https://192.168.1.196:47990,https://sunshine-sarah.heywoodlh.io";
      };
    };
  };

  hardware.nvidia.moduleParams.nvidia.NVreg_EnableResizableBar = 1;

  # KDE is the console session; Niri is disabled on this host
  heywoodlh.umbriel.enable = mkForce false;

  #boot.loader.systemd-boot.edk2-uefi-shell.enable = true;
  boot.loader.systemd-boot.windows."11".efiDeviceHandle = "HD1i32768a1";

  environment.systemPackages = let
    reboot-windows = pkgs.writeShellScriptBin "reboot-windows" ''
      sudo ${pkgs.systemd}/bin/systemctl --boot-loader-entry="windows_11.conf" reboot
    '';
  in
    with pkgs; [
      steam-run
      reboot-windows
      clonehero
      aveyond
      aveyond-eans-quest
    ];

  networking = {
    interfaces = {
      enp0s31f6.wakeOnLan.enable = true;
      enp2s0.wakeOnLan.enable = true;
    };
    firewall.interfaces = {
      enp0s31f6.allowedTCPPorts = [47990];
      enp2s0.allowedTCPPorts = [47990];
    };
    firewall.allowedUDPPorts = [
      9
      5353 # shanocast
    ];
  };

  # Allow mdns for shanocast
  services.avahi = {
    enable = true;
    settings.reflector.enable-reflector = true;
    openFirewall = true;
  };

  # Keep magic-packet wake armed on both NICs after every resume, not just at link creation
  powerManagement.resumeCommands = ''
    ${pkgs.ethtool}/bin/ethtool -s enp0s31f6 wol g
    ${pkgs.ethtool}/bin/ethtool -s enp2s0 wol g
  '';

  # Suspend-to-idle keeps the NIC powered, so a magic packet still wakes the host
  boot.kernelParams = ["mem_sleep_default=s2idle"];

  systemd.sleep.settings.Sleep = {
    AllowHibernation = false;
    AllowHybridSleep = false;
    AllowSuspendThenHibernate = false;
  };

  home-manager.users.heywoodlh = let
    apple-music = pkgs.writeShellScriptBin "apple-music" ''
      ${pkgs.google-chrome}/bin/google-chrome-stable --password-store=basic --app=https://music.apple.com
    '';
    apple-music-desktop = {
      name = "Apple Music";
      command = "${apple-music}/bin/apple-music";
    };
  in {
    # Sunshine captures HDMI-A-1 over KMS, so a blanked/DPMS-off output tears the stream down.
    # Never turn the display off or dim it. The host itself may still suspend after 30 min idle
    # (standby == suspend-to-idle, which keeps the NIC powered so wake-on-lan still works).
    programs.plasma = {
      kscreenlocker = {
        autoLock = false;
        lockOnResume = false;
      };
      powerdevil.AC = {
        turnOffDisplay.idleTimeout = "never";
        dimDisplay.enable = false;
        autoSuspend.action = "sleep";
        autoSuspend.idleTimeout = 1800;
        whenSleepingEnter = "standby";
      };
      # powerdevil 6.8 keeps this boolean beside the timeout; System Settings writes both when
      # "Turn off screen" is set to Never, and plasma-manager does not manage the boolean.
      configFile."powerdevilrc"."AC/Display".TurnOffDisplayWhenIdle = false;
    };

    heywoodlh.home = {
      applications = [
        apple-music-desktop
      ];
      autostart = [
        apple-music-desktop
      ];
    };
  };

  security.sudo.extraConfig = ''
    heywoodlh ALL=(ALL) NOPASSWD:/run/current-system/sw/bin/reboot-windows
  '';

  # Enable 32 bit audio for Aveyond/older games
  services.pulseaudio.support32Bit = true;

  fileSystems."/mnt/ssd0" = {
    device = "/dev/disk/by-uuid/767C97A37C975D25";
    fsType = "ntfs3";
    options = ["rw" "uid=1000" "nofail"];
  };
  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-uuid/C2E61A2DE61A21E9";
    fsType = "ntfs3";
    options = ["rw" "uid=1000" "nofail"];
  };
  fileSystems."/mnt/hdd0" = {
    device = "/dev/disk/by-uuid/00CA2333CA2323FE";
    fsType = "ntfs3";
    options = ["rw" "uid=1000" "nofail"];
  };
  fileSystems."/mnt/hdd1" = {
    device = "/dev/disk/by-uuid/3008899808895E2A";
    fsType = "ntfs3";
    options = ["rw" "uid=1000" "nofail"];
  };

  systemd.services = {
    nvidia_oc = {
      enable = lib.mkForce true;
      serviceConfig.ExecStart = lib.mkForce "${pkgs.writeShellScript "sarah-nvidia-oc" ''
        ${pkgs.steam-run}/bin/steam-run ${pkgs.nvidia_oc}/bin/nvidia_oc set --index 0 --power-limit 385000 --freq-offset 100 --mem-offset 500 || true
        ${config.hardware.nvidia.package.bin}/bin/nvidia-smi -pl 385 || true
      ''}";
    };
    ntfsfix-ssd0-startup = {
      description = "Fix NTFS dirty bit on /mnt/ssd0 before mounting";
      wantedBy = ["mnt-ssd0.mount"];
      before = ["mnt-ssd0.mount"];
      path = with pkgs; [
        ntfsprogs
        util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ntfsfix --clear-dirty /dev/disk/by-uuid/767C97A37C975D25
      '';
    };
    ntfsfix-windows-startup = {
      description = "Fix NTFS dirty bit on /mnt/windows before mounting";
      wantedBy = ["mnt-windows.mount"];
      before = ["mnt-windows.mount"];
      path = with pkgs; [
        ntfsprogs
        util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ntfsfix --clear-dirty /dev/disk/by-uuid/C2E61A2DE61A21E9
      '';
    };
    ntfsfix-hdd0-startup = {
      description = "Fix NTFS dirty bit on /mnt/hdd0 before mounting";
      wantedBy = ["mnt-hdd0.mount"];
      before = ["mnt-hdd0.mount"];
      path = with pkgs; [
        ntfsprogs
        util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ntfsfix --clear-dirty /dev/disk/by-uuid/00CA2333CA2323FE
      '';
    };
    ntfsfix-hdd1-startup = {
      description = "Fix NTFS dirty bit on /mnt/hdd1 before mounting";
      wantedBy = ["mnt-hdd1.mount"];
      before = ["mnt-hdd1.mount"];
      path = with pkgs; [
        ntfsprogs
        util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ntfsfix --clear-dirty /dev/disk/by-uuid/3008899808895E2A
      '';
    };
  };
}
