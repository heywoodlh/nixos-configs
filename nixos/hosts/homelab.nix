{
  pkgs,
  lib,
  ...
}: let
  ollama_pull = pkgs.writeShellScriptBin "ollama-pull" ''
    models=("llama3:8b" "llama3.1:8b" "deepseek-coder:6.7b" "mistral:7b" "gemma3:4b" "qwen3:8b")
    # Pull existing models
    ${pkgs.ollama}/bin/ollama list | awk '{print $1}' | xargs -I {} ${pkgs.ollama}/bin/ollama pull "{}"
    for model in "''${models[@]}"
    do
      ${pkgs.ollama}/bin/ollama pull "''${model}"
    done
  '';
  fixIntelSymlink = pkgs.writeShellScriptBin "fix-intel-symlink.sh" ''
    symlink="/dev/dri/by-path/pci-0000:03:00.0-platform-simple-framebuffer.0-card"
    if [ -L "$symlink" ] && [ ! -e "$symlink" ]
    then
      sudo systemctl stop k3s.service
      echo "Removing broken symlink to GPU"
      sudo rm "$symlink"
      sudo systemctl start k3s.service
    fi
  '';
  k3s-health = pkgs.writeShellScriptBin "k3s-health.sh" ''
    # Script to check if k3s is healthy, reboot after five minutes if not
    export KUBECONFIG="''${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"

    echo "Using KUBECONFIG: $KUBECONFIG"

    MAX_RETRIES=60
    for (( i=1; i<=MAX_RETRIES; i++ )); do
        if sudo --preserve-env=KUBECONFIG kubectl get nodes &> /dev/null
        then
          echo "Successfully connected to Kubernetes cluster."
          exit 0
        fi
        if [ $i -lt $MAX_RETRIES ]; then
          echo "Command failed. Retrying in 10 seconds..."
          sleep 10
        fi
    done
    echo "Failed to connect to cluster after maximum retries (10 minutes reached). Rebooting."
    sudo shutdown -r now
  '';
in {
  imports = [
    # Include the results of the hardware scan.
    ./homelab-hardware.nix
    ../roles/monitoring/syslog-ng/server.nix
    ../roles/monitoring/syslog-ng/client.nix
    ../roles/monitoring/osquery.nix
    ../roles/nixos/cache.nix
    ../roles/home-automation/homebridge.nix
    ../roles/monitoring/ntfy-signal.nix
    ../roles/nixos/cache-populator.nix
    ../roles/media/plex.nix
    ../roles/media/youtube.nix
    ../roles/monitoring/iperf.nix
    ../roles/storage/nfs-media.nix
    ../roles/remote-access/wol.nix
  ];

  # Reachable over tailscale0 (a trusted interface); 8080 is taken by nomad's hostPort
  heywoodlh.nix-llama = {
    enable = false;
    host = "0.0.0.0";
    port = 8090;
    opencode.enable = false;
  };

  # Bootloader.
  boot.loader.efi.efiSysMountPoint = "/boot/efi";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.hostName = "homelab"; # Define your hostname

  boot.kernelPackages = pkgs.linuxPackages_xanmod;

  # ZFS
  boot.extraModulePackages = [
    pkgs.linuxKernel.packages.linux_xanmod.zfs_unstable
  ];
  boot.zfs.package = pkgs.zfs_unstable;
  boot.zfs.forceImportRoot = false;
  boot.supportedFilesystems = ["zfs"];
  boot.kernelParams = [
    "zfs.zfs_arc_max=34359738368"
    # keep i915 on card0 (see the GPU note below); simpledrm is built into this
    # kernel (CONFIG_DRM_SIMPLEDRM=y), so module_blacklist cannot disable it
    "initcall_blacklist=sysfb_init"
  ];
  services.nix-serve.enable = lib.mkForce false;
  systemd.services.zfs-mount.enable = true;
  networking.hostId = "fd838b2e"; # Set a unique host ID for ZFS

  nixpkgs.config.allowUnfree = true;
  # Make sure opengl is enabled
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  fileSystems."/media/data-ssd" = {
    device = "/dev/disk/by-uuid/ad1b8750-51fb-4270-b0c2-739276f30a95";
    fsType = "ext4";
    options = [
      "defaults"
      # the enclosure enumerates its LUNs late; the default 90s gives up early
      "x-systemd.device-timeout=300"
      "x-systemd.mount-timeout=300"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /media/data-ssd/tdarr-temp 0775 995 995 -"
    "d /media/data-ssd/harbor 0755 root root -"
    "d /media/data-ssd/harbor/registry 0750 10000 10000 -"
    "d /media/data-ssd/harbor/database 0750 999 999 -"
    "d /media/data-ssd/harbor/redis 0750 999 999 -"
  ];

  # Enable mullvad wireguard
  networking.wg-quick.interfaces = {
    mullvad = {
      address = ["10.73.97.192/32"];
      privateKeyFile = "/root/wgkey";
      listenPort = 51820;

      peers = [
        {
          publicKey = "sSoow0tFfqSrZIUhFRaGsTvwQsUTe33RA/9PLn93Cno=";
          allowedIPs = ["10.64.0.1/24"];
          endpoint = "69.4.234.9:51820";
          persistentKeepalive = 25;
        }
      ];
    };
  };

  # Forward port 1080 to tailscale interface to mullvad
  networking = {
    nftables.enable = lib.mkForce false;
    firewall = {
      enable = true;
      allowedUDPPorts = [
        5353 # home-assistant homekit bridge
        9995
        8555 # go2rtc udp
      ];
      allowedTCPPorts = [
        80
        1080
        443
        3389
        5900
        21063 # home-assistant homekit bridge
        1984 # go2rtc home-assistant
        32001 # immich
        25565 # minecraft bedrock
        32222 # homebridge eufy security
      ];
      extraCommands = "iptables -t nat -A POSTROUTING -d 10.64.0.1 -p tcp -m tcp --dport 1080 -j MASQUERADE";
    };
    nat = {
      enable = true;
      internalInterfaces = ["mullvad"];
      externalInterface = "tailscale0";
      forwardPorts = [
        {
          sourcePort = 1080;
          proto = "tcp";
          destination = "10.64.0.1:1080";
        }
      ];
    };
  };

  heywoodlh.defaults.bluetooth = true;
  heywoodlh.nixos.k3s = {
    enable = true;
    package = pkgs.k3s_1_34;
    disable = ["traefik"];
    clusterCidr = "10.42.0.0/16";
    serviceCidr = "10.43.0.0/16";
    nodeCidrMaskSize = 16;
    nodeIp = "192.168.1.22";
    tlsSans = ["homelab" "nix-nvidia" "100.108.77.60"];
    clusterInterface = "tailscale0";
    registries.mirrors = let
      harbor = "http://127.0.0.1:30002";
      proxy = project: {
        endpoint = [harbor];
        rewrite."^(.*)$" = "${project}/$1";
      };
    in {
      "harbor.barn-banana.ts.net".endpoint = [harbor "http://harbor.barn-banana.ts.net"];
      "docker.io" = proxy "dockerhub";
      "ghcr.io" = proxy "ghcr";
      "quay.io" = proxy "quay";
    };
    kubeconfigUser = "heywoodlh";
    cleanupFailedAdmission = true;
    nofileLimit = 9192;
    kubelet = {
      maxPods = 250;
      systemReserved.memory = "40Gi";
      kubeReserved.memory = "8Gi";
      evictionHard = {
        "memory.available" = "2Gi";
        "nodefs.available" = "10%";
        "imagefs.available" = "10%";
      };
      evictionSoft."memory.available" = "6Gi";
      evictionSoftGracePeriod."memory.available" = "1m";
      serializeImagePulls = false;
      maxParallelImagePulls = 3;
    };
    shutdownGracePeriodByPodPriority = [
      {
        priority = 0;
        seconds = 30;
      }
      {
        priority = 100000;
        seconds = 60;
      }
      {
        priority = 2000000000;
        seconds = 20;
      }
    ];
    cascade = {
      enable = true;
      excludeNamespaces = [
        "kube-system"
        "kube-public"
        "kube-node-lease"
        "coredns"
        "cert-manager"
        "istio-system"
        "tailscale"
        "upbound-system"
      ];
      dependencies = [
        {
          namespace = "kube-system";
          name = "onepassword-connect";
        }
        {
          namespace = "kube-system";
          name = "onepassword-connect-operator";
        }
        {
          namespace = "tailscale";
          name = "operator";
        }
        {
          namespace = "kube-system";
          kind = "daemonset";
          name = "intel-gpu-plugin";
        }
        {
          namespace = "istio-system";
          name = "istiod";
        }
        {
          namespace = "istio-system";
          name = "plex-gateway";
        }
        {
          namespace = "istio-system";
          name = "immich-gateway";
        }
        {
          namespace = "istio-system";
          name = "immich-tailscale-gateway";
        }
      ];
      nodeResources = ["gpu.intel.com/i915"];
    };
  };

  virtualisation.docker.enable = true;
  environment.systemPackages = with pkgs; [
    docker
    ollama_pull
    nfdump
    runc
    k3s-health
  ];

  services = {
    syncthing = {
      enable = true;
      user = "heywoodlh";
      dataDir = "/home/heywoodlh/Sync";
      configDir = "/home/heywoodlh/.config/syncthing";
    };
  };
  # allow building ARM64 things
  boot.binfmt.emulatedSystems = ["aarch64-linux"];

  services.cron = {
    enable = true;
    systemCronJobs = [
      "0 0 * * *      root    ${ollama_pull}/bin/ollama-pull"
      "*/5 * * * *    root    ${fixIntelSymlink}/bin/fix-intel-symlink.sh"
      "*/5 4-6 * * 0  root    ${k3s-health}/bin/k3s-health.sh"
    ];
  };

  systemd.timers."k3s-weekly-maintenance" = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "Sun *-*-* 04:00:00";
      Unit = "k3s-weekly-maintenance.service";
      Persistent = true;
    };
  };

  systemd.services."k3s-weekly-maintenance" = {
    description = "Weekly k3s maintenance: stop k3s, clean CNI state, restart k3s";
    script = ''
      systemctl stop k3s.service
      rm -rf /var/lib/cni/networks/cbr0/
      systemctl start k3s.service
    '';
    path = with pkgs; [systemd coreutils];
    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };
  };

  # Resolve too many open files error
  # https://discourse.nixos.org/t/unable-to-fix-too-many-open-files-error/27094/7
  # https://askubuntu.com/a/1451118
  systemd.settings.Manager.DefaultLimitNOFILE = 2048; # defaults to 1024 if unset
  boot.kernel.sysctl = {
    "fs.inotify.max_user_instances" = 1024;
  };

  # Route mullvad through Tailscale
  services.tailscale.extraSetFlags = lib.mkForce [
    "--accept-dns"
    "--stateful-filtering"
    "--accept-routes=false"
  ];

  # Hack to enable i915 driver for Intel GPU (for Kubernetes)
  services.xserver.videoDrivers = [
    "i915"
  ];
  # simpledrm binds the EFI framebuffer before i915 exists and takes card0, so
  # i915 lands on card1 and /dev/dri/by-path grows a second, short-lived node
  # (pci-0000:03:00.0-platform-simple-framebuffer.0-card). The intel-gpu plugin
  # hands out every match, and kubelet caches the allocation, so a GPU pod that
  # started in that window never mounts again. sysfb_init creates the
  # framebuffer device simpledrm binds to; skipping it leaves i915 as card0.
  boot.initrd.kernelModules = ["i915"];

  # Do not start k3s if media drives fail
  systemd.services.k3s = let
    mediaMounts = [
      "media-data\\x2dssd.mount"
      "media-home\\x2dmedia-disk1.mount"
      "media-home\\x2dmedia-disk2.mount"
      "media-home\\x2dmedia-disk3.mount"
    ];
  in {
    after = mediaMounts;
    requires = mediaMounts;
    # systemd does not retry a .mount that failed, and the default start limit
    # (5 starts / 10s) makes k3s give up for good while a USB disk is still
    # enumerating. Keep retrying every 30s until the media mounts are up.
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig.RestartSec = lib.mkForce "30s";
  };

  # A .mount that failed is never retried by systemd, so nudge the media
  # mounts back up for the first ten minutes of a boot.
  systemd.services.media-mount-retry = {
    wantedBy = ["multi-user.target"];
    serviceConfig.Type = "oneshot";
    script = ''
      retry() {
        if ! systemctl is-active --quiet "$1"; then
          pending=1
          echo "media-mount-retry: starting $1"
          systemctl reset-failed "$1" 2>/dev/null || true
          systemctl start "$1" 2>/dev/null || true
        fi
      }

      for _ in $(seq 1 20); do
        pending=0
        retry 'media-data\x2dssd.mount'
        retry 'media-home\x2dmedia-disk1.mount'
        retry 'media-home\x2dmedia-disk2.mount'
        retry 'media-home\x2dmedia-disk3.mount'
        [ "$pending" -eq 0 ] && exit 0
        sleep 30
      done
      exit 1
    '';
  };

  # The USB enclosure sometimes never exposes its LUNs for an entire boot.
  # Reboot when a media device is missing, at most six times in a row, so a
  # dead disk cannot turn the host into an endless reboot loop.
  systemd.services.media-guard = {
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "media-guard";
    };
    script = let
      uuids = [
        "ad1b8750-51fb-4270-b0c2-739276f30a95" # data-ssd
        "8f645e4b-0544-4ce9-8797-7dfe7f85df5a" # home-media/disk1
        "7d1d10dd-392d-47ce-b178-bffd2295637e" # home-media/disk2
        "ac098647-fb71-497f-89ac-8015224e1288" # home-media/disk3
      ];
      maxReboots = 6;
    in ''
      missing=""
      for uuid in ${builtins.concatStringsSep " " uuids}; do
        [ -b "/dev/disk/by-uuid/$uuid" ] || missing="$missing $uuid"
      done

      if [ -z "$missing" ]; then
        rm -f /var/lib/media-guard/reboots
        exit 0
      fi

      attempt=0
      if [ -f /var/lib/media-guard/reboots ]; then
        attempt=$(cat /var/lib/media-guard/reboots)
      fi
      if [ "$attempt" -ge ${toString maxReboots} ]; then
        echo "media-guard: missing:$missing after $attempt reboots, leaving the host up"
        exit 0
      fi

      attempt=$((attempt + 1))
      echo "$attempt" > /var/lib/media-guard/reboots
      echo "media-guard: missing:$missing, rebooting (attempt $attempt/${toString maxReboots})"
      systemctl reboot
    '';
  };

  systemd.timers.media-guard = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "10min";
      OnUnitActiveSec = "10min";
      AccuracySec = "30s";
    };
  };

  # Use avahi for home-assistant service discovery
  services.avahi = {
    enable = true;
    settings.reflector.enable-reflector = true;
    openFirewall = true;
  };

  # Data_pool including dedicated immich ZFS device/mountpoint
  # Created with: `sudo zfs create -o canmount=on -o mountpoint=/media/data_pool/immich data_pool/immich`
  boot.zfs.extraPools = ["data_pool"];

  heywoodlh.backup.server = true;
  heywoodlh.cloudflared = true;
  heywoodlh.rayhunter = {
    enable = false;
    ntfy = "http://ntfy.barn-banana.ts.net";
    user = "rayhunter";
    interface = "enp5s0f0u8";
    port = 6767;
  };

  heywoodlh.sshd.mfa = true;

  virtualisation.docker.daemon.settings = {
    data-root = "/media/data_pool/docker";
  };

  # NextDNS
  networking.nameservers = [
    "45.90.28.89"
    "45.90.30.89"
  ];
}
