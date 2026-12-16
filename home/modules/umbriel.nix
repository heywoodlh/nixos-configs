{
  myPkgs,
  config,
  pkgs,
  nixpkgs-stable,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.umbriel;
  pkgs-stable = import nixpkgs-stable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  umbrielBin = "${cfg.package}/bin/umbriel";
  umbrielMsg = "${umbrielBin} msg";
  noctaliaBin = "${config.heywoodlh.home.noctalia.runtime}/bin/noctalia";
  noctaliaMsg = "${noctaliaBin} msg";
  onepasswordCfg = config.heywoodlh.home.onepassword;
  homeDir = config.home.homeDirectory;
  waitForChordRelease = pkgs.writers.writePython3 "wait-for-chord-release" {} ''
    import fcntl
    import glob
    import time

    # Ctrl, Super, CapsLock (caps:super) and S
    CHORD = (29, 97, 125, 126, 58, 31)
    EVIOCGKEY = (2 << 30) | (96 << 16) | (ord("E") << 8) | 0x18


    def held():
        for path in glob.glob("/dev/input/event*"):
            state = bytearray(96)
            try:
                with open(path, "rb") as device:
                    fcntl.ioctl(device, EVIOCGKEY, state)
            except OSError:
                continue
            if any(state[key // 8] >> (key % 8) & 1 for key in CHORD):
                return True
        return False


    deadline = time.monotonic() + 2
    while held() and time.monotonic() < deadline:
        time.sleep(0.02)
  '';
  onepasswordToggle = pkgs.writeShellScriptBin "1password-toggle.sh" ''
    if ! ps aux | grep -i "1password" | grep -iq silent; then
      ${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --silent --ozone-platform=wayland &
    fi
    # Quick Access must map after the chord is released or 1Password repeats a key it never saw released (niri#4826)
    ${waitForChordRelease}
    ${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --quick-access
  '';
  screenshotScript = pkgs.writeShellScriptBin "screenshot.sh" ''
    screenshot_path="${homeDir}/Downloads/screenshot.png"
    archive_dir="${homeDir}/Pictures/screenshots/$(${pkgs.hostname}/bin/hostname)"
    ${pkgs.coreutils}/bin/mkdir -p "$archive_dir"
    ${pkgs.grim}/bin/grim -g "$(${pkgs.slurp}/bin/slurp -d)" - \
      | ${pkgs.coreutils}/bin/tee "$screenshot_path" "$archive_dir/$(${pkgs.coreutils}/bin/date +%Y-%m-%d-%H:%M:%S).png" \
      | ${pkgs.wl-clipboard}/bin/wl-copy
  '';
  screenrecordScript = pkgs.writeShellScriptBin "screenrecord.sh" ''
    ${pkgs.coreutils}/bin/mkdir -p "${homeDir}/Videos"
    filename="${homeDir}/Videos/$(date +%Y-%m-%d_%H-%M-%S).mp4"
    ${pkgs-stable.wf-recorder}/bin/wf-recorder -g "$(${pkgs-stable.slurp}/bin/slurp)" -t -f "$filename"
    ${pkgs.libnotify}/bin/notify-send "Screenrecord" "Saved to $filename"
  '';
  screenrecordKillScript = pkgs.writeShellScriptBin "screenrecord-kill.sh" ''
    ${pkgs.procps}/bin/killall -SIGINT wf-recorder
  '';
  battpopScript = pkgs.writeShellScriptBin "battpop.sh" ''
    ${pkgs.libnotify}/bin/notify-send "$(${pkgs.acpi}/bin/acpi -b | ${pkgs.gnugrep}/bin/grep -Eo '[0-9]+%' | ${pkgs.coreutils}/bin/head -1)"
  '';
  ghosttyQuickTerminal = pkgs.writeShellScriptBin "ghostty-quick-terminal.sh" ''
    if ! ${pkgs.systemd}/bin/busctl --user status com.mitchellh.ghostty >/dev/null 2>&1; then
      ${pkgs.util-linux}/bin/setsid ${config.heywoodlh.home.ghostty.package}/bin/ghostty --gtk-single-instance=true --initial-window=false --quit-after-last-window-closed=false >/dev/null 2>&1 &
      for _ in $(${pkgs.coreutils}/bin/seq 1 50); do
        ${pkgs.systemd}/bin/busctl --user status com.mitchellh.ghostty >/dev/null 2>&1 && break
        ${pkgs.coreutils}/bin/sleep 0.1
      done
    fi
    exec ${config.heywoodlh.home.ghostty.package}/bin/ghostty +toggle-quick-terminal
  '';
  displayPanelScript = pkgs.writeShellScriptBin "display-config.sh" ''
    exec ${noctaliaMsg} panel-toggle prponkshe/umbriel-displays:panel
  '';
  mirrorPanelScript = pkgs.writeShellScriptBin "screen-mirror.sh" ''
    exec ${noctaliaMsg} panel-toggle elijaharch/wl-screen-mirror:controls
  '';
  footSession = "${pkgs.foot}/bin/foot -e ${myPkgs.tmux}/bin/tmux new-session";

  umbrielSettings = {
    include = {
      files = optionals (cfg.outputs != {}) ["nixos-outputs.toml"];
      optional.files = ["outputs.toml"];
    };

    general = {
      mod_key = "Super";
      show_cheatsheet = false;
      autostart =
        [
          noctaliaBin
          "${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --start --components=secrets"
          "${pkgs.ydotool}/bin/ydotoold"
          "${pkgs.dbus}/bin/dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP"
          "${pkgs.gsettings-desktop-schemas}/bin/gsettings set org.gnome.desktop.interface color-scheme prefer-dark"
        ]
        ++ optional onepasswordCfg.enable "${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --silent"
        ++ optional config.heywoodlh.home.librewolf.enable "${pkgs.xdg-utils}/bin/xdg-settings set default-web-browser librewolf.desktop"
        ++ optional (config.heywoodlh.home.keyring.autostartCommand != null) config.heywoodlh.home.keyring.autostartCommand;
    };

    input = {
      keyboard.options = "caps:super";
      touchpad = {
        tap = true;
        tap_and_drag = false;
        natural_scroll = true;
        disable_while_typing = true;
      };
      mouse.natural_scroll = false;
    };

    appearance = {
      prefer_no_csd = true;
      border_width = 2;
      corner_radius = 0;
      shadow.enabled = false;
    };

    colors.border = {
      focused = "#88c0d0";
      unfocused = "#4c566a";
    };

    layout = {
      mode = "scrolling";
      gap = 5;
      extent_presets = [0.333 0.5 0.667];
      scrolling.default_extent_fraction = 0.5;
    };

    keybinds =
      {
        "Super+Return" = {
          action = "spawn ${footSession}";
          repeat = false;
        };
        "Super+O" = {
          action = "overview-toggle";
          repeat = false;
        };
        "Super+Q" = {
          action = "window-close";
          repeat = false;
        };
        "Ctrl+Alt+T" = {
          action = "spawn ${footSession}";
          repeat = false;
        };
        "Ctrl+grave" = {
          action = "spawn ${ghosttyQuickTerminal}/bin/ghostty-quick-terminal.sh";
          repeat = false;
        };
        "Ctrl+Super+Space" = {
          action = "spawn ${pkgs.emote}/bin/emote";
          repeat = false;
        };
        "Super+Space" = {
          action = "spawn ${noctaliaMsg} panel-toggle launcher";
          repeat = false;
        };
        "Super+S" = {
          action = "spawn ${noctaliaMsg} panel-toggle control-center";
          repeat = false;
        };
        "Super+K" = {
          action = "spawn ${noctaliaMsg} panel-toggle control-center";
          repeat = false;
        };
        "Super+comma" = {
          action = "spawn ${noctaliaMsg} settings-toggle";
          repeat = false;
        };
        "Super+Shift+Slash" = {
          action = "cheatsheet-toggle";
          repeat = false;
        };
        "XF86AudioLowerVolume" = {
          action = "spawn ${noctaliaMsg} volume-down";
          allow_when_locked = true;
        };
        "XF86AudioRaiseVolume" = {
          action = "spawn ${noctaliaMsg} volume-up";
          allow_when_locked = true;
        };
        "XF86AudioMute" = {
          action = "spawn ${noctaliaMsg} volume-mute";
          allow_when_locked = true;
          repeat = false;
        };
        "Ctrl+Shift+Space" = {
          action = "spawn ${noctaliaMsg} media toggle";
          allow_when_locked = true;
        };
        "Ctrl+Shift+N" = {
          action = "spawn ${noctaliaMsg} media next";
          allow_when_locked = true;
        };
        "Ctrl+Shift+P" = {
          action = "spawn ${noctaliaMsg} media previous";
          allow_when_locked = true;
        };
        "XF86MonBrightnessUp" = {
          action = "spawn ${noctaliaMsg} brightness-up";
          allow_when_locked = true;
        };
        "XF86MonBrightnessDown" = {
          action = "spawn ${noctaliaMsg} brightness-down";
          allow_when_locked = true;
        };
        "Super+Shift+S" = {
          action = "spawn ${screenshotScript}/bin/screenshot.sh";
          repeat = false;
        };
        "Ctrl+Shift+B" = {
          action = "spawn ${battpopScript}/bin/battpop.sh";
          repeat = false;
        };
        "Super+Tab" = {
          action = "spawn ${noctaliaMsg} window-switcher hold";
          repeat = false;
        };
        "Super+Shift+Tab" = {
          action = "spawn ${noctaliaMsg} window-switcher hold reverse";
          repeat = false;
        };
        "Ctrl+Shift+E" = {
          action = "session-quit skip-confirmation";
          repeat = false;
        };
        "Ctrl+Shift+D" = {
          action = "spawn ${pkgs.libnotify}/bin/notify-send \"$(date +%T)\"";
          repeat = false;
        };
        "Ctrl+Super+H" = {
          action = "cheatsheet-toggle";
          repeat = false;
        };
        "Super+V" = {
          action = "window-toggle-floating";
          repeat = false;
        };
        "Super+F" = {
          action = "window-toggle-fullscreen";
          repeat = false;
        };
        "Super+backslash" = "window-cycle-primary-extent";
        "Super+Left" = "window-focus-left";
        "Super+Right" = "window-focus-right";
        "Super+Up" = "window-focus-up";
        "Super+Down" = "window-focus-down";
        "Super+1" = "workspace-switch 1";
        "Super+2" = "workspace-switch 2";
        "Super+3" = "workspace-switch 3";
        "Super+4" = "workspace-switch 4";
        "Ctrl+Shift+1" = "column-move-to-workspace 1";
        "Ctrl+Shift+2" = "column-move-to-workspace 2";
        "Ctrl+Shift+3" = "column-move-to-workspace 3";
        "Ctrl+Shift+4" = "column-move-to-workspace 4";
        "Super+bracketleft" = "window-focus-left";
        "Super+bracketright" = "window-focus-right";
        "Super+Page_Up" = "workspace-previous";
        "Super+Page_Down" = "workspace-next";
        "Ctrl+Shift+bracketleft" = "output-focus-left";
        "Ctrl+Shift+bracketright" = "output-focus-right";
        "Ctrl+Alt+Left" = "column-move-left";
        "Ctrl+Alt+Right" = "column-move-right";
        "Ctrl+Alt+Up" = "window-move-up";
        "Ctrl+Alt+Down" = "window-move-down";
      }
      // optionalAttrs config.heywoodlh.home.noctalia.lockScreen {
        "Super+L" = {
          action = "spawn ${noctaliaMsg} session lock";
          repeat = false;
        };
      }
      // optionalAttrs onepasswordCfg.enable {
        "Ctrl+Super+S" = {
          action = "spawn ${onepasswordToggle}/bin/1password-toggle.sh";
          repeat = false;
        };
      };

    window_rule = [
      {
        match.title = "^(Authentication Required|Authenticate|Open File|Save File|File Upload|Save As|Open|Choose.*|Select.*)$";
        default_floating = true;
        default_focused = true;
      }
      {
        match.title = "^(Quick Access — 1Password)$";
        default_floating = true;
        default_focused = true;
      }
      {
        match.app_id = "^(1password|com[.]onepassword[.]1Password)$";
        default_floating = true;
        default_focused = true;
      }
      {
        match.title = "^(Picture-in-Picture)$";
        default_floating = true;
        default_pinned = true;
        default_position = {
          x = 20;
          y = 20;
          anchor = "bottom_right";
        };
      }
      {
        match.app_id = "dev.noctalia.Noctalia";
        default_floating = true;
        default_floating_size_px = {
          width = 1080;
          height = 920;
        };
      }
      {
        match.app_id = "^dev.noctalia.UmbrielShortcuts$";
        default_floating = true;
        default_floating_size_px = {
          width = 940;
          height = 640;
        };
      }
      {
        match.app_id = "^librewolf$";
        default_maximize = true;
      }
    ];

    layer_rule = [
      {
        match.namespace = "^(noctalia|noctalia-.*)$";
        blur = true;
      }
      {
        match.namespace = "^(noctalia-bar-.*|noctalia-panel-click-shield)$";
        blur = false;
      }
    ];
  };
in {
  options.heywoodlh.home.umbriel = {
    enable = mkEnableOption "the Umbriel desktop environment";
    package = mkOption {
      type = types.package;
      default = pkgs.umbriel;
      defaultText = literalExpression "pkgs.umbriel";
      description = ''
        Umbriel package to install and configure.
      '';
    };
    outputs = mkOption {
      type = types.attrsOf (pkgs.formats.toml {}).type;
      default = {};
      example = {
        eDP-1.scale = 2;
      };
      description = ''
        Umbriel `[output.<name>]` sections, keyed by connector or monitor identity.
      '';
    };
  };

  config = mkIf cfg.enable {
    heywoodlh.home.onepassword.package = mkDefault pkgs._1password-gui;
    heywoodlh.home.noctalia = {
      enable = mkDefault true;
      hotkeyCommand = mkDefault "exec ${umbrielMsg} cheatsheet-toggle";
      plugins = mkDefault [
        "prponkshe/umbriel-displays"
        "elijaharch/wl-screen-mirror"
      ];
    };

    home.sessionVariables = {
      NIXOS_OZONE_WL = "1";
      XCURSOR_THEME = "Adwaita";
      XCURSOR_SIZE = "24";
    };
    home.packages = with pkgs;
      [
        cfg.package
        acpi
        adwaita-icon-theme
        bluez
        brillo
        grim
        jq
        libnotify
        pavucontrol
        playerctl
        procps
        pulseaudio
        slurp
        socat
        util-linux
        pkgs-stable.wf-recorder
        wireplumber
        wl-clipboard
        wl-mirror
        xdg-utils
        ydotool
        screenshotScript
        screenrecordScript
        screenrecordKillScript
        battpopScript
        ghosttyQuickTerminal
        displayPanelScript
        mirrorPanelScript
      ]
      ++ optionals onepasswordCfg.enable [onepasswordToggle];

    xdg.desktopEntries = {
      screenrecord = {
        name = "Screenrecord";
        genericName = "recorder";
        comment = "Interactively record screen";
        exec = "${screenrecordScript}/bin/screenrecord.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "media-record";
      };
      screenrecord-kill = {
        name = "Screenrecord (Kill)";
        genericName = "recorder-kill";
        comment = "Kill recording screen";
        exec = "${screenrecordKillScript}/bin/screenrecord-kill.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "media-playback-stop";
      };
      screen-mirror = {
        name = "Screen mirror";
        genericName = "mirror";
        comment = "Mirror one display onto another";
        exec = "${mirrorPanelScript}/bin/screen-mirror.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "screen-share";
      };
      display-config = {
        name = "Display config";
        genericName = "monitors";
        comment = "Configure resolutions, refresh rates and display arrangement";
        exec = "${displayPanelScript}/bin/display-config.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "video-display";
      };
    };

    xdg.configFile =
      {
        "umbriel/config.toml".source = (pkgs.formats.toml {}).generate "umbriel-config.toml" umbrielSettings;
      }
      // optionalAttrs (cfg.outputs != {}) {
        "umbriel/nixos-outputs.toml".source = (pkgs.formats.toml {}).generate "umbriel-nixos-outputs.toml" {
          output = cfg.outputs;
        };
      };

    systemd.user.services.gnome-keyring-unlock = {
      Unit.Description = "Unlock the login keyring in sessions that have no login password";
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = pkgs.writeShellScript "unlock-login-keyring" ''
          pass=$(cat "${homeDir}/.config/keyring/login.password" 2>/dev/null) || exit 0
          [ -n "$pass" ] || exit 0
          printf '%s' "$pass" | ${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --unlock --components=secrets --replace
        '';
      };
      Install.WantedBy = ["default.target"];
    };

    systemd.user.services.umbriel-librewolf-first = {
      Unit.Description = "Move newly opened LibreWolf windows to the first column";
      Service = {
        Restart = "always";
        RestartSec = "5s";
        ExecStart = "${pkgs.writers.writePython3 "umbriel-librewolf-first" {} ''
          import glob
          import json
          import os
          import subprocess
          import time

          UMBRIEL = os.environ.get("UMBRIEL_BIN", "${umbrielBin}")
          MATCH = os.environ.get("UMBRIEL_FIRST_MATCH", "librewolf")
          RUNTIME = os.environ.get("XDG_RUNTIME_DIR", "/run/user/%d" % os.getuid())

          def displays():
              for sock in sorted(glob.glob(os.path.join(RUNTIME, "umbriel-wayland-*.sock"))):
                  yield os.path.basename(sock)[len("umbriel-") : -len(".sock")]

          def call(display, *args):
              env = dict(os.environ, WAYLAND_DISPLAY=display)
              return subprocess.run(
                  [UMBRIEL, *args], capture_output=True, text=True, timeout=5, env=env
              ).stdout

          def json_call(display, *args):
              try:
                  return json.loads(call(display, *args))
              except (subprocess.TimeoutExpired, json.JSONDecodeError, OSError):
                  return None

          seen = {}

          while True:
              for display in displays():
                  if display not in seen:
                      seen[display] = {w.get("id") for w in (json_call(display, "windows", "--json") or []) if isinstance(w, dict)}
                      continue
                  focused = json_call(display, "focused-window", "--json")
                  if not isinstance(focused, dict) or not focused.get("id"):
                      continue
                  wid = focused["id"]
                  if wid in seen[display]:
                      continue
                  seen[display].add(wid)
                  if MATCH in (focused.get("app_id") or "").lower() and (focused.get("column") or -1) > 0:
                      call(display, "msg", "column-move-to-first")
              time.sleep(1)
        ''}";
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
