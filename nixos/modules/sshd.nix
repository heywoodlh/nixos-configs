{
  config,
  pkgs,
  lib,
  myPkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.sshd;
  tmux = myPkgs.tmux;
  cloudflareTmux =
    if cfg.cloudflare.tmuxSession == null
    then ""
    else
      pkgs.writeShellScript "cloudflare-tmux" ''
        session=${escapeShellArg cfg.cloudflare.tmuxSession}
        ${tmux}/bin/tmux has-session -t "$session" 2>/dev/null || ${tmux}/bin/tmux new-session -d -s "$session"
        ${tmux}/bin/tmux set-option -t "$session" status on
        exec ${tmux}/bin/tmux attach -t "$session"
      '';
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
    cloudflare = {
      enable = mkOption {
        default = false;
        description = ''
          Accept Cloudflare Access short-lived certificates from the browser SSH terminal.
        '';
        type = types.bool;
      };
      ca = mkOption {
        default = null;
        description = ''
          Cloudflare SSH CA public key for the Access application, from Zero Trust → Access
          controls → Service credentials → SSH.
        '';
        type = types.nullOr types.lines;
      };
      tmuxSession = mkOption {
        default = null;
        description = ''
          Put browser logins straight into this tmux session, creating it when it is absent.
        '';
        type = types.nullOr types.str;
      };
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
        allowedTCPPorts = lib.optionals (cfg.tailscale == false) [22];
        # For Mosh
        allowedUDPPortRanges = lib.optionals (cfg.tailscale == false) [
          {
            from = 60000;
            to = 61000;
          }
        ];
        # Always allow on Tailscale
        interfaces.tailscale0 = {
          allowedTCPPorts = [
            22
          ];
          allowedUDPPortRanges = [
            {
              from = 60000;
              to = 61000;
            }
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
          if cfg.mfa
          then "publickey,keyboard-interactive"
          else if cfg.duo
          then "publickey keyboard-interactive"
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
          autopush=${
            if config.security.duosec.autopush
            then "yes"
            else "no"
          }
          prompts=${toString config.security.duosec.prompts}
          fallback_local_ip=no
          EOF
          chown root:root /etc/duo/pam_duo.conf
        '';
      };
    }

    (mkIf (cfg.cloudflare.enable && cfg.cloudflare.ca != null) {
      environment.etc."ssh/cloudflare-ca.pub".text = cfg.cloudflare.ca;

      services.openssh.settings = {
        TrustedUserCAKeys = "/etc/ssh/cloudflare-ca.pub";
        # The browser terminal only offers plain hmac-sha2 MACs.
        Macs = [
          "hmac-sha2-512-etm@openssh.com"
          "hmac-sha2-256-etm@openssh.com"
          "umac-128-etm@openssh.com"
          "hmac-sha2-512"
          "hmac-sha2-256"
        ];
      };
    })

    (mkIf (cfg.cloudflare.enable && cfg.cloudflare.tmuxSession != null) {
      # cloudflared reaches sshd over loopback, so only browser logins match.
      services.openssh.extraConfig = ''
        Match Address 127.0.0.1,::1
          ForceCommand ${cloudflareTmux}
        Match all
      '';
    })
  ]);
}
