{
  lib,
  inputs,
  nixos-hardware,
  ...
}: {
  imports = [
    inputs.disko.nixosModules.disko
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
    # No flake export for the Coffee Lake profile (i7-9750H, UHD 630)
    "${nixos-hardware}/common/cpu/intel/coffee-lake"
  ];

  disko.devices = {
    disk.main = {
      type = "disk";
      device = "/dev/nvme0n1";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            type = "EF00";
            size = "1G";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = ["fmask=0077" "dmask=0077"];
            };
          };
          root = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              settings.allowDiscards = true;
              content = {
                type = "lvm_pv";
                vg = "pool";
              };
            };
          };
        };
      };
    };
    lvm_vg.pool = {
      type = "lvm_vg";
      lvs = {
        swap = {
          size = "8G";
          content = {
            type = "swap";
            discardPolicy = "both";
          };
        };
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "thunderbolt"
    "usb_storage"
    "uas"
    "sd_mod"
    "usbhid"
    "vfat"
    "nls_cp437"
    "nls_iso8859-1"
  ];
  boot.kernelModules = ["kvm-intel"];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.enableRedistributableFirmware = true;

  services.lvm.enable = true;
  services.thermald.enable = true;
  services.homed.enable = true;

  services.fwupd.enable = true;

  # Never sleep so SSH stays reachable; the display still blanks
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };
  services.logind.settings.Login.IdleAction = "ignore";
  boot.kernelParams = ["consoleblank=600"];

  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/settings-daemon/plugins/power" = {
        sleep-inactive-ac-type = "blank";
        sleep-inactive-ac-timeout = 900;
      };
    }
  ];

  heywoodlh.sshd.enable = true;
}
