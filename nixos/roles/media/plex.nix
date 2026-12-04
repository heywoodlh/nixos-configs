{pkgs, ...}: {
  networking.firewall.allowedTCPPorts = [
    8081
    8181
    8082
    32400 # running in Kubernetes, have to specify here because services.plex.enable = false
  ];

  boot.supportedFilesystems = [
    "btrfs"
    "zfs"
  ];

  # Mountpoint configured via: `sudo zfs set mountpoint=/media/config services_pool/config`
  boot.zfs.extraPools = ["services_pool"];
  #fileSystems."/media/config" = {
  #  device = "services_pool/config";
  #  fsType = "zfs";
  #};

  fileSystems."/media/home-media/disk1" = {
    device = "/dev/disk/by-uuid/8f645e4b-0544-4ce9-8797-7dfe7f85df5a";
    fsType = "btrfs";
    options = [
      "defaults"
      "space_cache=v2"
      "nofail"
      # the enclosure enumerates its LUNs late; the default 90s gives up early
      "x-systemd.device-timeout=300"
      "x-systemd.mount-timeout=300"
    ];
  };

  fileSystems."/media/home-media/disk2" = {
    device = "/dev/disk/by-uuid/7d1d10dd-392d-47ce-b178-bffd2295637e";
    fsType = "btrfs";
    options = [
      "defaults"
      "space_cache=v2"
      "nofail"
      # the enclosure enumerates its LUNs late; the default 90s gives up early
      "x-systemd.device-timeout=300"
      "x-systemd.mount-timeout=300"
    ];
  };

  fileSystems."/media/home-media/disk3" = {
    device = "/dev/disk/by-uuid/ac098647-fb71-497f-89ac-8015224e1288";
    fsType = "btrfs";
    options = [
      "defaults"
      "space_cache=v2"
      "nofail"
      # the enclosure enumerates its LUNs late; the default 90s gives up early
      "x-systemd.device-timeout=300"
      "x-systemd.mount-timeout=300"
    ];
  };

  users.groups.media = {};
  users.users.media = {
    group = "media";
    isSystemUser = true;
    uid = 995;
  };

  # TODO remove after nixpkgs merges plex security update into unstable
  nixpkgs.overlays = [
    (_final: prev: {
      customplex = prev.plex.override {
        plexRaw = prev.plexRaw.overrideAttrs (old: rec {
          pname = "plexmediaserver";
          version = "1.42.1.10060-4e8b05daf";
          src = prev.fetchurl {
            url = "https://downloads.plex.tv/plex-media-server-new/${version}/debian/plexmediaserver_${version}_amd64.deb";
            sha256 = "sha256:1x4ph6m519y0xj2x153b4svqqsnrvhq9n2cxjl50b9h8dny2v0is";
          };
          passthru =
            old.passthru
            // {
              inherit version;
            };
        });
      };
    })
  ];

  services.plex = let
  in {
    enable = false; # running in Kubernetes
    package = pkgs.customplex;
    openFirewall = true;
    dataDir = "/media/config/services/plex";
    user = "media";
    extraPlugins = [
      (builtins.path {
        name = "Audnexus.bundle";
        path = pkgs.fetchFromGitHub {
          owner = "djdembeck";
          repo = "Audnexus.bundle";
          rev = "v1.3.1";
          sha256 = "sha256-HgbPZdKZq3uT44n+4owjPajBbkEENexyPwkFuriiqU4=";
        };
      })
      (builtins.path {
        name = "YouTube-Agent.bundle";
        path = pkgs.fetchFromGitHub {
          owner = "ZeroQI";
          repo = "YouTube-Agent.bundle";
          rev = "e63f7a81b3493cf522a3d58276bc2ed117ed206c";
          sha256 = "sha256-W1lY9uDqxkkKmxBDewQc/BOsZSK2CbKHRBTzTscR68Y=";
        };
      })
    ];
  };

  services.lidarr = {
    enable = false; # running in Kubernetes
    openFirewall = true;
    dataDir = "/media/config/services/lidarr";
    user = "media";
  };

  services.radarr = {
    enable = false; # running in Kubernetes
    openFirewall = true;
    dataDir = "/media/config/services/radarr";
    user = "media";
  };

  services.readarr = {
    enable = false; # running in Kubernetes
    openFirewall = true;
    dataDir = "/media/config/services/readarr";
    user = "media";
  };

  services.sonarr = {
    enable = false; # running in Kubernetes
    openFirewall = true;
    dataDir = "/media/config/services/sonarr";
    user = "media";
  };

  services.sabnzbd = {
    enable = false; # running in Kubernetes
    user = "media";
    configFile = "/media/config/services/sabnzbd/config.ini";
  };

  # https://github.com/NixOS/nixpkgs/issues/360592
  nixpkgs.config.permittedInsecurePackages = [
    "aspnetcore-runtime-6.0.36"
    "aspnetcore-runtime-wrapped-6.0.36"
    "dotnet-sdk-6.0.428"
    "dotnet-sdk-wrapped-6.0.428"
  ];

  virtualisation.oci-containers = {
    backend = "docker";
    containers = {
      # using Kubernetes for tautulli
      #tautulli = {
      #  image = "docker.io/linuxserver/tautulli:2.14.3";
      #  autoStart = true;
      #  volumes = [
      #    "/media/config/services/tautulli/config:/config"
      #    "/media/config/services/tautulli/scripts:/scripts"
      #    "${resolv-conf}:/etc/resolv.conf"
      #  ];
      #  extraOptions = [ "--network=host" ]; # For tailscale/ntfy.sh to work
      #};
      # using Kubernetes for openaudible
      #openaudible = {
      #  image = "docker.io/openaudible/openaudible:latest";
      #  autoStart = true;
      #  ports = ["3005:3000"];
      #  environment = {
      #    PGID = "995";
      #    PUID = "995";
      #  };
      #  volumes = [
      #    "/media/config/services/openaudible:/config/OpenAudible"
      #    "/media/home-media/disk2/books:/media/home-media/disk2/books"
      #    "${resolv-conf}:/etc/resolv.conf"
      #  ];
      #};
    };
  };
}
