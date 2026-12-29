{
  lib,
  pkgs,
  inputs,
  lanzaboote,
  nixos-hardware,
  ...
}: {
  imports = [
    inputs.disko.nixosModules.disko
    lanzaboote.nixosModules.lanzaboote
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
            size = "4G";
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
    disk.home = {
      type = "disk";
      device = "/dev/sda";
      content = {
        type = "gpt";
        partitions = {
          home = {
            size = "100%";
            content = {
              type = "luks";
              name = "crypthome";
              initrdUnlock = false;
              settings.allowDiscards = true;
              content = {
                type = "filesystem";
                format = "btrfs";
                mountpoint = "/home/heywoodlh";
                mountOptions = ["discard=async" "noatime" "x-systemd.growfs"];
              };
            };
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

  # i7-9750H is Coffee Lake: x86-64-v3 max, so the module's zen4 default would not boot.
  heywoodlh.nixos.cachyos-kernel.kernel = "linuxPackages-cachyos-bore-x86_64-v3";
  heywoodlh.nixos.nvidia-patch = true;
  # iGPU drives the display; the 3060 is loaded for headless CUDA only.
  services.xserver.videoDrivers = lib.mkForce ["modesetting" "nvidia"];

  # Secure Boot keys land on the ESP on first boot (firmware is in setup mode)
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.lanzaboote = {
    enable = true;
    autoEnrollKeys = {
      enable = true;
      includeMicrosoftKeys = true;
    };
    pkiBundle = "/var/lib/sbctl";
  };

  # TPM2 unseal for the root LUKS in stage 1, see systemd-cryptenroll in the install notes
  boot.initrd.systemd.tpm2.enable = true;
  boot.initrd.luks.devices.cryptroot.crypttabExtraOpts = ["tpm2-device=auto"];

  # /home unlocks from a keyfile on cryptroot, so only cryptroot ever prompts
  environment.etc.crypttab.text = ''
    crypthome /dev/disk/by-partlabel/disk-home-home /var/lib/cryptsetup-keys/crypthome.key luks,discard,keyfile-timeout=10s
  '';

  users.users.heywoodlh.extraGroups = ["tss"];
  environment.systemPackages = with pkgs; [
    moonlight-qt
    sbctl
    tpm2-tools
  ];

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
        sleep-inactive-ac-timeout = lib.gvariant.mkInt32 900;
      };
    }
  ];

  heywoodlh.sshd = {
    enable = true;
    duo = true;
    cloudflare = {
      enable = true;
      ca = ''
        ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBLcWxQ6j0bykA9BLUUjoJVIulba7gA9+KHfpPNJI9+Rg5652gXF21v2HCymmJ1NvoKpVb/c1+d3mKM6awuSv0js= open-ssh-ca@cloudflareaccess.org
        ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBIw+TC+Y9odZwbnNibTnexZE4keNCHTYLTUCfdHrT74bdqxWK2uuIDaFQTxN0XRaugSnR1oc0YRagnkMkqfZ7rE= open-ssh-ca@cloudflareaccess.org
      '';
      tmuxSession = "cloudflare";
    };
  };
  heywoodlh.cloudflared = true;

  home-manager.users.heywoodlh.imports = [../../home/roles/kiwix.nix];

  # Bluetooth Xbox pads bind to hid-microsoft, so udev only tags them as keyboards and SDL skips them.
  services.udev.extraRules = ''
    SUBSYSTEM=="input", ATTRS{name}=="Xbox Wireless Controller", ENV{ID_INPUT_JOYSTICK}="1"
    SUBSYSTEM=="hidraw", KERNELS=="0005:045E:*", GROUP="input", MODE="0660"
  '';

  heywoodlh.nixos.selkies = {
    enable = true;
    address = "100.88.18.11";
    cssScaling = true;
    keyframeInterval = 2;
    # CBR at the 8 Mbps default starves large updates and leaves stale macroblocks.
    rateControlMode = "crf";
    videoBitrate = "20000";
    useCpu = false;
    # Render with the GPU: llvmpipe tears under the shm-only capture compositor.
    headless.softwareRenderer = false;
    # Odd display sizes leave a partial H.264 macroblock at the edges.
    alignedResolution = true;
    # WebRTC has no media path through the Cloudflare tunnel; keep clients on MSE.
    mode = "websockets";
    dualMode = false;
    # The phone is the bottleneck: half the frames and half the bandwidth.
    framerate = "30";
    headless.enable = true;
    container.enable = true;
    passwordFile = "/home/heywoodlh/.config/remote-desktop/password";
  };
  home-manager.users.heywoodlh.heywoodlh.home.noctalia = {
    lockScreen = true;
    idleLock = true;
    idleScreenOff = true;
  };
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [8082];
}
