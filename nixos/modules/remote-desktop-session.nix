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
  runtimeDir = "/run/user/${toString cfg.uid}";
  hostname = "${config.networking.hostName}.barn-banana.ts.net";
  headlessService = "${user}-umbriel";
  # The headless stack gets a runtime dir of its own so its Wayland sockets can
  # never collide with, or be picked up as, the seat session's. Audio and the
  # session bus stay on the shared dir so the nested desktop keeps working.
  sessionDir =
    if cfg.headless.enable
    then "${runtimeDir}/headless"
    else runtimeDir;
  # Selkies' pixelflux creates the capture compositor inside the session dir;
  # Umbriel waits for whichever socket it publishes and nests under it.
  displayFile = "${sessionDir}/umbriel-display";
  umbrielPackage = config.programs.umbriel.package.override {
    wlroots_0_20 = pkgs.wlroots_0_20.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/wlroots-wayland-shm-without-dmabuf.patch];
    });
  };
  umbriel = "${umbrielPackage}/bin/umbriel";
  sessionUnits = ["display-manager.service"] ++ optional cfg.headless.enable "${headlessService}.service";
  selkies = pkgs.callPackage "${nixtop-source}/pkgs/selkies/package.nix" {};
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
  findSocket = ''
    for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
      if [ -S "$socket" ]; then
        WAYLAND_DISPLAY="''${socket##*/}"
        break
      fi
    done
  '';
  waitForUmbriel = ''
    for _ in {1..300}; do
      [ -s "${displayFile}" ] && break
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    if [ ! -s "${displayFile}" ]; then
      echo "Umbriel never published its Wayland socket" >&2
      exit 1
    fi
    WAYLAND_DISPLAY="$(${pkgs.coreutils}/bin/cat "${displayFile}")"
    export WAYLAND_DISPLAY
  '';
  waitForDesktop = ''
    WAYLAND_DISPLAY=
    for _ in {1..300}; do
      ${findSocket}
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
  options.heywoodlh.nixos.remote-desktop = {
    enable = mkOption {
      default = false;
      description = ''
        Stream a user's Umbriel session over VNC and Selkies.
        The password is read from `passwordFile`; services are skipped until it exists.
      '';
      type = types.bool;
    };
    user = mkOption {
      default = config.heywoodlh.defaults.user.name;
      defaultText = literalExpression "config.heywoodlh.defaults.user.name";
      description = ''
        User whose Umbriel session is streamed.
      '';
      type = types.str;
    };
    uid = mkOption {
      default = config.heywoodlh.defaults.user.uid;
      defaultText = literalExpression "config.heywoodlh.defaults.user.uid";
      description = ''
        UID of the streamed user.
      '';
      type = types.int;
    };
    address = mkOption {
      default = "127.0.0.1";
      description = ''
        Address services listen on.
      '';
      type = types.str;
    };
    passwordFile = mkOption {
      default = "/opt/remote-desktop/password";
      description = ''
        File containing the VNC and Selkies basic-auth password.
      '';
      type = types.str;
    };
    vncPort = mkOption {
      default = 5900;
      description = ''
        Port wayvnc listens on.
      '';
      type = types.port;
    };
    selkiesPort = mkOption {
      default = 8082;
      description = ''
        Port Selkies listens on.
      '';
      type = types.port;
    };
    cssScaling = mkOption {
      default = false;
      description = ''
        Stream Selkies at the browser's CSS resolution instead of its device pixels, so HiDPI clients such as Retina Macs get a lower resolution that the browser scales up.
      '';
      type = types.bool;
    };
    mode = mkOption {
      default = null;
      description = ''
        Streaming mode handed to Selkies (`--mode`): `webrtc` or `websockets`. Upstream defaults
        to websockets, which routes video through MSE and is far less forgiving than WebRTC.
      '';
      type = types.nullOr (types.enum ["webrtc" "websockets"]);
    };
    encoder = mkOption {
      default = null;
      description = ''
        Video encoder handed to Selkies (`--encoder`), e.g. `h264enc`, `h264enc-striped` or `jpeg`.
      '';
      type = types.nullOr types.str;
    };
    framerate = mkOption {
      default = null;
      description = ''
        Selkies framerate range handed to `--framerate`, e.g. `30` or `30-60`.
      '';
      type = types.nullOr types.str;
    };
    rateControlMode = mkOption {
      default = null;
      description = ''
        Rate control handed to Selkies (`--rate-control-mode`). Upstream defaults to `cbr` at
        8000 kbps, which starves large screen updates and leaves stale macroblocks on the client.
      '';
      type = types.nullOr (types.enum ["cbr" "crf"]);
    };
    videoBitrate = mkOption {
      default = null;
      description = ''
        Selkies video bitrate handed to `--video-bitrate`, in kbps.
      '';
      type = types.nullOr types.str;
    };
    keyframeInterval = mkOption {
      default = null;
      description = ''
        Seconds between recovery keyframes. Selkies keeps an infinite GOP by default, so a
        client that misses a reference frame shows stale regions until it reconnects.
      '';
      type = types.nullOr types.numbers.nonnegative;
    };
    headless = {
      enable = mkOption {
        default = false;
        description = ''
          Run Umbriel nested in Selkies' virtual Wayland compositor as a system service, without a display manager or physical output.
        '';
        type = types.bool;
      };
    };
    container = {
      enable = mkOption {
        default = false;
        description = ''
          Run the session services in a NixOS container instead of on the host.
        '';
        type = types.bool;
      };
      name = mkOption {
        default = "selkies";
        description = ''
          Name of the container that runs the session services.
        '';
        type = types.str;
      };
    };
  };

  config = mkIf (cfg.enable && !cfg.container.enable) (mkMerge [
    {
      assertions = [
        {
          assertion = config.users.users.${user}.uid == null || config.users.users.${user}.uid == cfg.uid;
          message = "Remote desktop user ${user} must have UID ${toString cfg.uid}.";
        }
      ];

      systemd.services = {
        selkies = {
          description = "Selkies stream of the ${config.networking.hostName} Umbriel session";
          wantedBy = ["multi-user.target"];
          after =
            if cfg.headless.enable
            then [
              "home-manager-${user}.service"
              "user@${toString cfg.uid}.service"
              "systemd-user-sessions.service"
              "systemd-logind.service"
            ]
            else sessionUnits;
          unitConfig.ConditionPathExists = cfg.passwordFile;
          environment =
            {
              XDG_RUNTIME_DIR = sessionDir;
              PIPEWIRE_RUNTIME_DIR = runtimeDir;
              PULSE_SERVER = "unix:${runtimeDir}/pulse/native";
              DBUS_SESSION_BUS_ADDRESS = "unix:path=${runtimeDir}/bus";
              PYTHONUNBUFFERED = "1";
              SELKIES_GAMEPAD_ENABLED = "false";
              SELKIES_PRINTING_ENABLED = "false";
              SELKIES_ADDR = "127.0.0.1" + optionalString (cfg.address != "127.0.0.1") ",${cfg.address}";
              SELKIES_USE_CPU = "true";
            }
            // optionalAttrs cfg.cssScaling {
              SELKIES_USE_CSS_SCALING = "true";
            }
            // optionalAttrs cfg.headless.enable {
              SELKIES_WAYLAND = "true";
            };
          serviceConfig = {
            User = user;
            PAMName = "login";
            WorkingDirectory = homeDir;
            LoadCredential = "password:${cfg.passwordFile}";
            ExecStartPre = optional cfg.headless.enable (pkgs.writeShellScript "selkies-session-dir" ''
              ${pkgs.coreutils}/bin/install -d -m 0700 "${sessionDir}"
              ${pkgs.coreutils}/bin/rm -f "${sessionDir}"/wayland-* "${sessionDir}"/.ydotool_socket
            '');
            ExecStart = pkgs.writeShellScript "${user}-selkies" ''
              # pam_systemd resets XDG_RUNTIME_DIR, so set the session dir after PAM has run.
              export XDG_RUNTIME_DIR="${sessionDir}"
              ${optionalString (!cfg.headless.enable) waitForDesktop}
              SELKIES_BASIC_AUTH_PASSWORD=$(<"$CREDENTIALS_DIRECTORY/password")
              export SELKIES_BASIC_AUTH_PASSWORD
              exec ${getExe selkies} ${concatStringsSep " " (filter (arg: arg != "") [
                "--port=${toString cfg.selkiesPort}"
                (optionalString (!cfg.headless.enable) "--wayland=true --wayland-host-display=\"$WAYLAND_DISPLAY\"")
                "--basic-auth-user=${user}"
                (optionalString (cfg.mode != null) "--mode=${cfg.mode}")
                (optionalString (cfg.encoder != null) "--encoder=${cfg.encoder}")
                (optionalString (cfg.framerate != null) "--framerate=${cfg.framerate}")
                (optionalString (cfg.videoBitrate != null) "--video-bitrate=${cfg.videoBitrate}")
                (optionalString (cfg.rateControlMode != null) "--rate-control-mode=${cfg.rateControlMode}")
                (optionalString (cfg.keyframeInterval != null) "--keyframe-interval=${toString cfg.keyframeInterval}")
              ])}
            '';
            Restart = "always";
            RestartSec = "5s";
          };
        };

        wayvnc = {
          description = "VNC access to the ${config.networking.hostName} Umbriel session";
          wantedBy = ["multi-user.target"];
          after =
            if cfg.headless.enable
            then ["home-manager-${user}.service" "user@${toString cfg.uid}.service" "${headlessService}.service"]
            else sessionUnits;
          requires = optional cfg.headless.enable "${headlessService}.service";
          unitConfig.ConditionPathExists = cfg.passwordFile;
          environment = {
            XDG_RUNTIME_DIR = sessionDir;
            SELKIES_PORT = toString cfg.selkiesPort;
            SELKIES_USER = user;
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
              export XDG_RUNTIME_DIR="${sessionDir}"
              key="$STATE_DIRECTORY/rsa.pem"
              [ -e "$key" ] || ${getExe pkgs.openssl} genrsa -traditional -out "$key" 4096
              cert="$STATE_DIRECTORY/tls-cert.pem"
              tlsKey="$STATE_DIRECTORY/tls-key.pem"
              [ -e "$cert" ] || ${getExe pkgs.openssl} req -x509 -newkey ec \
                -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3650 \
                -subj "/CN=${hostname}" \
                -addext "subjectAltName=DNS:${hostname}" \
                -keyout "$tlsKey" -out "$cert"
              ${
                if cfg.headless.enable
                then waitForUmbriel
                else waitForDesktop
              }
              ${pkgs.coreutils}/bin/cat >"$RUNTIME_DIRECTORY/config" <<EOF
              address=${cfg.address}
              port=${toString cfg.vncPort}
              enable_auth=true
              username=${user}
              password=$(<"$CREDENTIALS_DIRECTORY/password")
              rsa_private_key_file=$key
              certificate_file=$cert
              private_key_file=$tlsKey
              EOF
              exec ${vncResize} ${getExe wayvnc} -L debug -C "$RUNTIME_DIRECTORY/config"
            '';
            Restart = "always";
            RestartSec = "5s";
          };
        };
      };
    }

    (mkIf cfg.headless.enable {
      users.users.${user}.extraGroups = ["render" "video"];

      systemd.services.${headlessService} = {
        description = "Umbriel session for ${user} inside the Selkies virtual display";
        wantedBy = ["multi-user.target"];
        # The session retries until selkies publishes its socket; never rate-limit it.
        startLimitIntervalSec = 0;
        after = [
          "selkies.service"
          "home-manager-${user}.service"
          "user@${toString cfg.uid}.service"
          "systemd-user-sessions.service"
          "systemd-logind.service"
        ];
        requires = ["selkies.service"];
        partOf = ["selkies.service"];
        environment = {
          XDG_RUNTIME_DIR = sessionDir;
          PIPEWIRE_RUNTIME_DIR = runtimeDir;
          PULSE_SERVER = "unix:${runtimeDir}/pulse/native";
          DBUS_SESSION_BUS_ADDRESS = "unix:path=${runtimeDir}/bus";
          XDG_SESSION_TYPE = "wayland";
          XDG_CURRENT_DESKTOP = "umbriel";
          WLR_RENDERER_FORCE_SOFTWARE = "1";
        };
        serviceConfig = {
          User = user;
          PAMName = "login";
          WorkingDirectory = homeDir;
          ExecStartPre = "${pkgs.coreutils}/bin/install -d -m 0700 ${sessionDir}";
          ExecStart = pkgs.writeShellScript "${user}-umbriel" ''
            # pam_systemd resets XDG_RUNTIME_DIR, so set the session dir after PAM has run.
            export XDG_RUNTIME_DIR="${sessionDir}"
            capture=""
            for _ in {1..600}; do
              for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
                [ -S "$socket" ] || continue
                capture="''${socket##*/}"
                break 2
              done
              ${pkgs.coreutils}/bin/sleep 0.5
            done
            if [ -z "$capture" ]; then
              # Retried by Restart=always; a failed start must not abort a system switch.
              echo "no capture compositor socket in $XDG_RUNTIME_DIR" >&2
              exit 0
            fi
            export WAYLAND_DISPLAY="$capture"
            # Compare socket inodes, not names: a stale socket left by a killed
            # compositor reuses the same name and would otherwise look unchanged.
            before="$(${pkgs.coreutils}/bin/stat -c %i "$XDG_RUNTIME_DIR"/wayland-* 2>/dev/null | tr '\n' ' ')"
            rm -f "${displayFile}"
            ${umbriel} &
            pid=$!
            for _ in {1..300}; do
              for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
                [ -S "$socket" ] || continue
                inode="$(${pkgs.coreutils}/bin/stat -c %i "$socket" 2>/dev/null)"
                case " $before " in
                  *" $inode "*) continue ;;
                esac
                echo "''${socket##*/}" > "${displayFile}"
                break 2
              done
              ${pkgs.coreutils}/bin/sleep 0.1
            done
            wait "$pid"
          '';
          Restart = "always";
          RestartSec = "5s";
        };
      };
    })
  ]);
}
