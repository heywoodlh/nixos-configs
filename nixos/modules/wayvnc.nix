{
  config,
  lib,
  pkgs,
  nixtop-source,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.wayvnc;
  user = cfg.user;
  homeDir = config.users.users.${user}.home;
  runtimeDir =
    if cfg.runtimeDir != null
    then cfg.runtimeDir
    else "/run/user/${toString cfg.uid}";
  wayvnc = pkgs.wayvnc.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [
        "${nixtop-source}/nixosModules/containerServices/nixtop/wayvnc-recapture-on-resize.patch"
      ];
  });
  vncResize = pkgs.writers.writePython3 "${user}-vnc-resize" {
    libraries = [pkgs.python3Packages.aiohttp];
    flakeIgnore = ["E501"];
  } (builtins.readFile "${nixtop-source}/nixosModules/containerServices/nixtop/vnc-resize.py");
  killWayvnc = pkgs.writeShellScript "${user}-wayvnc-kill" ''
    ${pkgs.procps}/bin/pkill -u ${user} -x wayvnc || true
  '';
  waitForDisplay = ''
    for _ in {1..300}; do
      [ -s "${cfg.displayFile}" ] && break
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    if [ ! -s "${cfg.displayFile}" ]; then
      echo "no Wayland display published in ${cfg.displayFile}" >&2
      exit 1
    fi
    WAYLAND_DISPLAY="$(${pkgs.coreutils}/bin/cat "${cfg.displayFile}")"
    export WAYLAND_DISPLAY
  '';
  waitForDesktop = ''
    WAYLAND_DISPLAY=
    for _ in {1..300}; do
      for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
        if [ -S "$socket" ]; then
          WAYLAND_DISPLAY="''${socket##*/}"
          break
        fi
      done
      [ -n "$WAYLAND_DISPLAY" ] && break
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    export WAYLAND_DISPLAY
    if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
      echo "no Wayland socket in $XDG_RUNTIME_DIR after 30s; is the desktop session running?" >&2
      exit 1
    fi
  '';
in {
  options.heywoodlh.nixos.wayvnc = {
    enable = mkOption {
      default = false;
      description = ''
        Expose a Wayland session over VNC with TLS and password authentication.
        The password is read from `passwordFile`; the service is skipped until it exists.
      '';
      type = types.bool;
    };
    user = mkOption {
      default = config.heywoodlh.defaults.user.name;
      defaultText = literalExpression "config.heywoodlh.defaults.user.name";
      description = ''
        User whose session is captured.
      '';
      type = types.str;
    };
    uid = mkOption {
      default = config.heywoodlh.defaults.user.uid;
      defaultText = literalExpression "config.heywoodlh.defaults.user.uid";
      description = ''
        UID of the captured user.
      '';
      type = types.int;
    };
    address = mkOption {
      default = "127.0.0.1";
      description = ''
        Address wayvnc listens on.
      '';
      type = types.str;
    };
    port = mkOption {
      default = 5900;
      description = ''
        Port wayvnc listens on.
      '';
      type = types.port;
    };
    passwordFile = mkOption {
      default = "/opt/remote-desktop/password";
      description = ''
        File containing the VNC password.
      '';
      type = types.str;
    };
    runtimeDir = mkOption {
      default = null;
      description = ''
        `XDG_RUNTIME_DIR` the service runs in. Defaults to `/run/user/<uid>`; set it to a
        per-session directory when a headless session must not share the seat's sockets.
      '';
      type = types.nullOr types.str;
    };
    displayFile = mkOption {
      default = null;
      description = ''
        File publishing the Wayland display name to capture. When unset, the first Wayland
        socket in `runtimeDir` is used.
      '';
      type = types.nullOr types.str;
    };
    tlsHostname = mkOption {
      default = "${config.networking.hostName}.barn-banana.ts.net";
      defaultText = literalExpression ''"''${config.networking.hostName}.barn-banana.ts.net"'';
      description = ''
        Hostname in the generated certificate's common name and subject alternative name.
      '';
      type = types.str;
    };
    openFirewall = mkOption {
      default = true;
      description = ''
        Allow `port` on the Tailscale interface.
      '';
      type = types.bool;
    };
    after = mkOption {
      default = [];
      description = ''
        Units the service starts after.
      '';
      type = types.listOf types.str;
    };
    requires = mkOption {
      default = [];
      description = ''
        Units the service requires.
      '';
      type = types.listOf types.str;
    };
    resizeBridge = {
      enable = mkOption {
        default = true;
        description = ''
          Wrap wayvnc so a client-requested resize is forwarded to Selkies.
        '';
        type = types.bool;
      };
      selkiesPort = mkOption {
        default = 8082;
        description = ''
          Selkies port the resize bridge talks to.
        '';
        type = types.port;
      };
      selkiesUser = mkOption {
        default = cfg.user;
        defaultText = literalExpression "config.heywoodlh.nixos.wayvnc.user";
        description = ''
          Selkies basic-auth user the resize bridge authenticates as.
        '';
        type = types.str;
      };
    };
  };

  config = mkIf cfg.enable {
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = optional cfg.openFirewall cfg.port;

    systemd.services.wayvnc = {
      description = "VNC access to the ${config.networking.hostName} Wayland session";
      wantedBy = ["multi-user.target"];
      inherit (cfg) after requires;
      unitConfig.ConditionPathExists = cfg.passwordFile;
      environment = {
        XDG_RUNTIME_DIR = runtimeDir;
        SELKIES_PORT = toString cfg.resizeBridge.selkiesPort;
        SELKIES_USER = cfg.resizeBridge.selkiesUser;
      };
      serviceConfig = {
        User = user;
        PAMName = "login";
        WorkingDirectory = homeDir;
        LoadCredential = "password:${cfg.passwordFile}";
        StateDirectory = "${user}-wayvnc";
        StateDirectoryMode = "0700";
        RuntimeDirectory = "${user}-wayvnc";
        RuntimeDirectoryMode = "0700";
        UMask = "0077";
        ExecStartPre = killWayvnc;
        ExecStopPost = killWayvnc;
        ExecStart = pkgs.writeShellScript "${user}-wayvnc" ''
          # pam_systemd resets XDG_RUNTIME_DIR, so set the session dir after PAM has run.
          export XDG_RUNTIME_DIR="${runtimeDir}"
          key="$STATE_DIRECTORY/rsa.pem"
          [ -e "$key" ] || ${getExe pkgs.openssl} genrsa -traditional -out "$key" 4096
          cert="$STATE_DIRECTORY/tls-cert.pem"
          tlsKey="$STATE_DIRECTORY/tls-key.pem"
          [ -e "$cert" ] || ${getExe pkgs.openssl} req -x509 -newkey ec \
            -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3650 \
            -subj "/CN=${cfg.tlsHostname}" \
            -addext "subjectAltName=DNS:${cfg.tlsHostname}" \
            -keyout "$tlsKey" -out "$cert"
          ${
            if cfg.displayFile != null
            then waitForDisplay
            else waitForDesktop
          }
          ${pkgs.coreutils}/bin/cat >"$RUNTIME_DIRECTORY/config" <<EOF
          address=${cfg.address}
          port=${toString cfg.port}
          enable_auth=true
          username=${user}
          password=$(<"$CREDENTIALS_DIRECTORY/password")
          rsa_private_key_file=$key
          certificate_file=$cert
          private_key_file=$tlsKey
          EOF
          exec ${optionalString cfg.resizeBridge.enable "${vncResize} "}${getExe wayvnc} -L debug -C "$RUNTIME_DIRECTORY/config"
        '';
        Restart = "always";
        RestartSec = "5s";
      };
    };
  };
}
