{ config, pkgs, lib, ... }:

with lib;

let
  cfg = config.heywoodlh.sshd;
in {
  options.heywoodlh.sshd = {
    mfa = mkOption {
      default = false;
      description = ''
        Require an SSH key and Duo approval.
      '';
      type = types.bool;
    };
    duo = mkOption {
      default = false;
      description = ''
        Allow Duo approval when an SSH key is unavailable.
      '';
      type = types.bool;
    };
    tailscale = mkOption {
      default = false;
      description = ''
        Restrict SSH to Tailscale.
      '';
      type = types.bool;
    };
  };

  config = mkIf cfg.enable (mkMerge [
    (mkIf cfg.mfa {
      heywoodlh.sshd.duo = mkForce true;
    })
    {
    heywoodlh.defaults.enable = true;
    networking.firewall = {
      enable = true;
      allowedTCPPorts = lib.optionals (cfg.tailscale == false) [ 22 ];
      # For Mosh
      allowedUDPPortRanges = lib.optionals (cfg.tailscale == false) [
        { from = 60000; to = 61000; }
      ];
      # Always allow on Tailscale
      interfaces.tailscale0 = {
        allowedTCPPorts = [
          22
        ];
        allowedUDPPortRanges = [
          { from = 60000; to = 61000; }
        ];
      };
    };

    security.duosec = {
      pam.enable = cfg.duo;
      ssh.enable = cfg.duo;
      host = "api-cb5d3f60.duosecurity.com";
      failmode = "secure";
      autopush = true;
      prompts = 1;
      secretKeyFile = "/root/duo.key";
      integrationKey = "DI677924DNVV70FMD1DA";
    };

    services.openssh.settings = {
      AuthenticationMethods =
        if cfg.mfa then "publickey,keyboard-interactive"
        else if cfg.duo then "publickey keyboard-interactive"
        else "publickey";
      UsePAM = cfg.duo;
    };

    security.pam.services.sshd.text = lib.optionalString cfg.duo ''
      account required pam_unix.so

      auth required ${pkgs.duo-unix}/lib/security/pam_duo.so

      session required pam_env.so conffile=/etc/pam/environment readenv=0
      session required pam_unix.so
      session required pam_loginuid.so
      session optional ${pkgs.systemd}/lib/security/pam_systemd.so
    '';

    # pam_duo reads /etc/duo/pam_duo.conf, which security.duosec only writes for login_duo
    systemd.services.duo-pam-config = lib.mkIf cfg.duo {
      wantedBy = ["sysinit.target"];
      before = ["sshd.service"];
      unitConfig.DefaultDependencies = false;
      serviceConfig.Type = "oneshot";
      script = ''
        [ -s /root/duo.key ] || exit 0
        install -d -m 0755 /etc/duo
        umask 0077
        cat > /etc/duo/pam_duo.conf <<EOF
        [duo]
        ikey=${config.security.duosec.integrationKey}
        skey=$(cat /root/duo.key)
        host=${config.security.duosec.host}
        failmode=${config.security.duosec.failmode}
        pushinfo=no
        autopush=${if config.security.duosec.autopush then "yes" else "no"}
        prompts=${toString config.security.duosec.prompts}
        fallback_local_ip=no
        EOF
        chown root:root /etc/duo/pam_duo.conf
      '';
    };
    }
  ]);
}
