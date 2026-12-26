{
  config,
  lib,
  pkgs,
  nixtop-source,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.remote-desktop;
  user = cfg.user;
  homeDir = config.users.users.${user}.home;
in {
  imports = [./remote-desktop-session.nix];

  config = mkIf cfg.enable (mkMerge [
    {
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [cfg.vncPort];
    }

    (mkIf cfg.headless.enable {
      heywoodlh.umbriel.enable = true;

      home-manager.users.${user} = {
        heywoodlh.home.umbriel.enable = true;
        heywoodlh.home.noctalia = {
          idleLock = mkDefault false;
          idleScreenOff = mkDefault false;
        };
        heywoodlh.home.keyring.autoUnlock = true;
      };
    })

    (mkIf cfg.container.enable {
      # nspawn refuses a bind mount whose source is missing.
      systemd.tmpfiles.rules = ["d /var/lib/remote-desktop 0700 root root -"];

      containers.${cfg.container.name} = {
        autoStart = true;
        privateNetwork = false;
        specialArgs = {inherit nixtop-source;};
        bindMounts = {
          "${homeDir}" = {
            hostPath = homeDir;
            isReadOnly = false;
          };
          "/run/opengl-driver" = {
            hostPath = "/run/opengl-driver";
            isReadOnly = true;
          };
          "/var/lib/remote-desktop" = {
            hostPath = "/var/lib/remote-desktop";
            isReadOnly = true;
          };
        };
        config = {
          imports = [./remote-desktop-session.nix];
          # Reuse the host's package set so the container adds no store paths.
          nixpkgs.pkgs = pkgs;
          system.stateVersion = config.system.stateVersion;
          # Keep the VNC certificate CN on the tailnet name.
          networking.hostName = config.networking.hostName;
          # The container shares the host network namespace.
          networking.firewall.enable = false;
          users.users.${user} = {
            uid = cfg.uid;
            isNormalUser = true;
            home = homeDir;
            createHome = false;
            linger = true;
          };
          heywoodlh.nixos.remote-desktop = {
            inherit (cfg) enable user uid address passwordFile vncPort selkiesPort cssScaling mode encoder framerate rateControlMode videoBitrate keyframeInterval;
            headless.enable = cfg.headless.enable;
          };
        };
      };
    })
  ]);
}
