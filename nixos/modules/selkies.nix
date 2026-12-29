{
  config,
  lib,
  options,
  pkgs,
  nixtop-source,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.selkies;
  user = cfg.user;
  homeDir = config.users.users.${user}.home;
  runtimeDir = "/run/user/${toString cfg.uid}";
  headlessService = "${user}-${cfg.headless.compositor}";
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
      patches = (old.patches or []) ++ [./patches/wlroots-wayland-nested-session.patch];
    });
  };
  umbriel = "${umbrielPackage}/bin/umbriel";
  nestedCompositor =
    if cfg.headless.compositor == "niri"
    then "${pkgs.niri}/bin/niri"
    else umbriel;
  compositorIsUmbriel = cfg.headless.compositor == "umbriel";
  nestedDesktop =
    if cfg.headless.compositor == "niri"
    then "niri"
    else "umbriel";
  sessionUnits = ["display-manager.service"] ++ optional cfg.headless.enable "${headlessService}.service";
  selkies = pkgs.callPackage "${nixtop-source}/pkgs/selkies/package.nix" {};
  renderNodeSetup = ''
    render_node=""
    if [ -d /dev/dri ]; then
      for drv in /sys/class/drm/renderD*/device/driver; do
        target="$(${pkgs.coreutils}/bin/readlink -f "$drv" 2>/dev/null || true)"
        [ -n "$target" ] || continue
        case "$(${pkgs.coreutils}/bin/basename "$target")" in
          nvidia) continue ;;
        esac
        node="/dev/dri/$(${pkgs.coreutils}/bin/basename "$(${pkgs.coreutils}/bin/dirname "$(${pkgs.coreutils}/bin/dirname "$drv")")")"
        if [ -e "$node" ]; then
          render_node="$node"
          break
        fi
      done
    fi
  '';
  rendererSetup =
    if cfg.headless.softwareRenderer
    then "export WLR_RENDERER_FORCE_SOFTWARE=1"
    else ''
      ${renderNodeSetup}
      ${optionalString (cfg.headless.renderDevice != null) ''render_node="${cfg.headless.renderDevice}"''}
      if [ -n "$render_node" ]; then
        export WLR_RENDER_DRM_DEVICE="$render_node"
      else
        # No usable node: stay on the software renderer rather than refuse to start.
        export WLR_RENDERER_FORCE_SOFTWARE=1
      fi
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
  options.heywoodlh.nixos.selkies = {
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
        WebRTC has no media path through a Cloudflare tunnel (no UDP, no TURN), so a client that
        switches to it gets a black stream.
      '';
      type = types.nullOr (types.enum ["webrtc" "websockets"]);
    };
    dualMode = mkOption {
      default = true;
      description = ''
        Let clients switch streaming mode from the UI. Turn this off to pin the deployment to
        `mode` and keep clients off a transport that cannot carry video here.
      '';
      type = types.bool;
    };
    encoder = mkOption {
      default = null;
      description = ''
        Video encoder handed to Selkies (`--encoder`), e.g. `h264enc`, `h264enc-striped` or `jpeg`.
      '';
      type = types.nullOr types.str;
    };
    useCpu = mkOption {
      default = true;
      description = ''
        Force software video encoding. Set this off to let Selkies probe the render node and
        encode with VA-API, falling back to the software encoder when the probe fails.
      '';
      type = types.bool;
    };
    framerate = mkOption {
      default = null;
      description = ''
        Selkies framerate range handed to `--framerate`, e.g. `30` or `30-60`.
      '';
      type = types.nullOr types.str;
    };
    alignedResolution = mkOption {
      default = false;
      description = ''
        Force the display resolution to a multiple of 16 pixels. Odd sizes give H.264 a
        partial macroblock at the right and bottom edges, which some decoders paint as
        glitches; aligning costs at most 15 pixels of desktop.
      '';
      type = types.bool;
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
      compositor = mkOption {
        default = "umbriel";
        description = ''
          Compositor for the nested session. Niri renders through smithay's GLES renderer
          instead of SceneFX, and composites a nested session of its own; Umbriel's shm-only
          parent path is the one that has been tearing.
        '';
        type = types.enum ["umbriel" "niri"];
      };
      softwareRenderer = mkOption {
        default = true;
        description = ''
          Render the nested session with llvmpipe instead of the GPU. The parent compositor
          offers no dmabuf, so frames reach it through shared memory either way; turning this
          off moves the renderer itself onto the render node.
        '';
        type = types.bool;
      };
      renderDevice = mkOption {
        default = null;
        description = ''
          Render node the nested session renders on when `softwareRenderer` is off. SceneFX
          only picks a node by itself when the parent backend advertises dmabuf, which the
          shm-only parent does not, so this has to be named. Left null, the unit picks the
          first render node whose driver is not `nvidia` and falls back to llvmpipe if none.
        '';
        type = types.nullOr types.str;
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

  config = mkIf cfg.enable (mkMerge [
    (mkIf (!cfg.container.enable) (mkMerge [
      {
        assertions = [
          {
            assertion = config.users.users.${user}.uid == null || config.users.users.${user}.uid == cfg.uid;
            message = "Selkies user ${user} must have UID ${toString cfg.uid}.";
          }
        ];

        heywoodlh.nixos.wayvnc = {
          enable = true;
          inherit (cfg) user address passwordFile;
          uid = cfg.uid;
          runtimeDir = sessionDir;
          displayFile =
            if cfg.headless.enable
            then displayFile
            else null;
          after =
            if cfg.headless.enable
            then [
              "home-manager-${user}.service"
              "user@${toString cfg.uid}.service"
              "${headlessService}.service"
            ]
            else sessionUnits;
          requires = optional cfg.headless.enable "${headlessService}.service";
          resizeBridge.selkiesPort = cfg.selkiesPort;
        };

        systemd.services.selkies = {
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
            }
            // optionalAttrs cfg.useCpu {
              SELKIES_USE_CPU = "true";
            }
            // optionalAttrs (!cfg.dualMode) {
              SELKIES_ENABLE_DUAL_MODE = "false";
            }
            // optionalAttrs cfg.alignedResolution {
              SELKIES_FORCE_ALIGNED_RESOLUTION = "true";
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
      }

      (mkIf cfg.headless.enable {
        users.users.${user}.extraGroups = ["render" "video"];

        systemd.services.${headlessService} = {
          description = "${nestedDesktop} session for ${user} inside the Selkies virtual display";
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
          environment =
            {
              XDG_RUNTIME_DIR = sessionDir;
              PIPEWIRE_RUNTIME_DIR = runtimeDir;
              PULSE_SERVER = "unix:${runtimeDir}/pulse/native";
              DBUS_SESSION_BUS_ADDRESS = "unix:path=${runtimeDir}/bus";
              XDG_SESSION_TYPE = "wayland";
              XDG_CURRENT_DESKTOP = nestedDesktop;
            }
            // optionalAttrs (cfg.headless.compositor == "umbriel" && cfg.headless.softwareRenderer) {
              # llvmpipe defers draws to worker threads, so a buffer handed to the
              # parent before they finish arrives torn.
              MESA_GLTHREAD = "false";
              LP_NUM_THREADS = "0";
            };
          serviceConfig = {
            User = user;
            PAMName = "login";
            WorkingDirectory = homeDir;
            ExecStartPre = "${pkgs.coreutils}/bin/install -d -m 0700 ${sessionDir}";
            ExecStart = pkgs.writeShellScript "${user}-session" ''
              # pam_systemd resets XDG_RUNTIME_DIR, so set the session dir after PAM has run.
              export XDG_RUNTIME_DIR="${sessionDir}"
              ${optionalString (cfg.headless.compositor == "umbriel") rendererSetup}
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
              ${nestedCompositor} &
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
    ]))

    (optionalAttrs (options ? home-manager && options ? heywoodlh.umbriel) (mkIf cfg.headless.enable {
      heywoodlh.umbriel.enable = true;

      home-manager.users.${user} = {
        heywoodlh.home.umbriel.enable = mkIf compositorIsUmbriel true;
        heywoodlh.home.niri.enable = mkIf (!compositorIsUmbriel) true;
        # Both desktop modules pin this package, and one host can now enable both.
        heywoodlh.home.onepassword.package = mkForce pkgs._1password-gui;
        # Noctalia takes one hotkey command and the two desktops each want their own.
        heywoodlh.home.noctalia.hotkeyCommand =
          mkIf (!compositorIsUmbriel) (mkForce "exec ${pkgs.niri}/bin/niri msg action show-hotkey-overlay");
        heywoodlh.home.noctalia = {
          idleLock = mkDefault false;
          idleScreenOff = mkDefault false;
        };
        heywoodlh.home.keyring.autoUnlock = true;
      };
    }))

    (mkIf cfg.container.enable {
      # nspawn refuses a bind mount whose source is missing.
      systemd.tmpfiles.rules = ["d /var/lib/remote-desktop 0700 root root -"];

      # The container shares the host network namespace, so the host firewall admits VNC.
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [config.heywoodlh.nixos.wayvnc.port];

      containers.${cfg.container.name} = {
        autoStart = true;
        privateNetwork = false;
        specialArgs = {inherit nixtop-source;};
        # wlroots' allocator needs udmabuf: the software renderer has no DRM fd, so
        # it falls back to udmabuf for dmabuf buffers instead of gbm.
        allowedDevices = [
          {
            node = "/dev/udmabuf";
            modifier = "rwm";
          }
          {
            node = "char-drm";
            modifier = "rwm";
          }
        ];
        bindMounts = {
          "/dev/udmabuf" = {
            isReadOnly = false;
          };
          # Selkies probes the render node and encodes with VA-API when it comes up.
          "/dev/dri" = {
            isReadOnly = false;
          };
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
          imports = [./selkies.nix ./wayvnc.nix];
          # Reuse the host's package set so the container adds no store paths.
          nixpkgs.pkgs = pkgs;
          # The compositor loads its shaders from the system profile.
          programs.umbriel.enable = true;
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
          heywoodlh.nixos.selkies = {
            inherit (cfg) enable user uid address passwordFile selkiesPort cssScaling mode encoder framerate rateControlMode videoBitrate keyframeInterval useCpu dualMode alignedResolution;
            headless.enable = cfg.headless.enable;
            headless.compositor = cfg.headless.compositor;
            headless.softwareRenderer = cfg.headless.softwareRenderer;
            headless.renderDevice = cfg.headless.renderDevice;
          };
        };
      };
    })
  ]);
}
