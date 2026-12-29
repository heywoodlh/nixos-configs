{
  myPkgs,
  config,
  pkgs,
  nixpkgs-stable,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.niri;
  pkgs-stable = import nixpkgs-stable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  niri = "${config.wayland.windowManager.niri.package}/bin/niri";
  onepasswordCfg = config.heywoodlh.home.onepassword;
  homeDir = config.home.homeDirectory;
  noctaliaBin = "${config.heywoodlh.home.noctalia.runtime}/bin/noctalia";
  noctaliaMsg = "${noctaliaBin} msg";
  dmenu = "${noctaliaBin} dmenu";
  lockCmd = "${noctaliaMsg} session lock";
  # niri's on-demand integration freezes this host, so the satellite runs standalone on :0 with -ac.
  xwaylandSatellite = pkgs.writeShellScriptBin "xwayland-satellite" ''
    exec ${pkgs.xwayland-satellite}/bin/xwayland-satellite "$@" -ac
  '';
  # The udev rule for the LED grants wheel write access, so the lid handler needs no privilege.
  kbdBacklightMax = pkgs.writeShellScriptBin "kbd-backlight-max" ''
    for led in /sys/class/leds/*kbd_backlight; do
      [ -e "$led/brightness" ] || continue
      max=$(cat "$led/max_brightness" 2>/dev/null || echo 9)
      value=9
      [ "$value" -gt "$max" ] && value=$max
      echo "$value" > "$led/brightness" 2>/dev/null || true
    done
  '';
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
  onepasswordToggle = pkgs.writeShellScriptBin "1password-quick-access.sh" ''
    if ! ps aux | grep -i "1password" | grep -iq silent; then
      ${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --silent &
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
  monitorsScript = pkgs.writeShellScriptBin "monitors.sh" ''
    monitor=$(${niri} msg -j outputs | ${pkgs.jq}/bin/jq -r 'keys[]' | ${dmenu} -p "Monitor")
    [ -n "$monitor" ] && ${niri} msg action focus-monitor "$monitor"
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
  keybindHelper = pkgs.writeShellScriptBin "keybind-helper.sh" ''
    bind=$(${pkgs.gawk}/bin/awk '/^ *binds \{/,/^ *\}/' "$HOME/.config/niri/config.kdl" \
      | ${pkgs.gnugrep}/bin/grep -E '^ +[A-Za-z0-9+_.-]+ \{' \
      | ${dmenu} -p "Niri Keybinds")
    [ -z "$bind" ] && exit 0
    action=$(printf '%s' "$bind" | ${pkgs.gnused}/bin/sed -E 's/^ *[^ ]+ *\{ *//; s/ *\} *$//')
    ${niri} msg action $action
  '';
in {
  options.heywoodlh.home.niri = {
    enable = mkEnableOption "the Niri desktop environment";
    lockScreen = mkOption {
      default = true;
      description = "Enable the Noctalia lock screen, idle auto-lock and lock keybind.";
      type = types.bool;
    };
    idleScreenOff = mkOption {
      default = true;
      description = "Blank the display after Noctalia's idle screen-off timeout.";
      type = types.bool;
    };
  };

  config = mkIf cfg.enable {
    heywoodlh.home.onepassword.package = mkDefault pkgs._1password-gui;
    heywoodlh.home.onepassword.x11 = mkDefault true;
    heywoodlh.home.noctalia = {
      enable = mkDefault true;
      lockScreen = mkDefault cfg.lockScreen;
      idleScreenOff = mkDefault cfg.idleScreenOff;
      hotkeyCommand = mkDefault "exec ${niri} msg action show-hotkey-overlay";
    };
    home.sessionVariables = {
      NIXOS_OZONE_WL = "1";
      XCURSOR_THEME = "Adwaita";
      XCURSOR_SIZE = "24";
    };
    # unclutter is an X11 client that restart-loops without an X server; niri hides the cursor itself.
    services.unclutter.enable = mkForce false;
    home.packages = with pkgs;
      [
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
        xdg-utils
        ydotool
        screenshotScript
        screenrecordScript
        screenrecordKillScript
        battpopScript
        monitorsScript
        ghosttyQuickTerminal
        keybindHelper
        kbdBacklightMax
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
      monitor-switch = {
        name = "Monitor switch";
        genericName = "monitors";
        comment = "Focus another monitor";
        exec = "${monitorsScript}/bin/monitors.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "video-display";
      };
      keybind-helper = {
        name = "keybind-helper";
        genericName = "keybinds";
        comment = "Show Niri keybinds";
        exec = "${keybindHelper}/bin/keybind-helper.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "preferences-desktop-keyboard";
      };
    };

    # systemd starts user units in /, which spawned terminals inherit.
    xdg.configFile."systemd/user/niri.service.d/10-working-directory.conf".text = ''
      [Service]
      WorkingDirectory=~
    '';

    wayland.windowManager.niri = {
      enable = true;
      # niri's on-demand Xwayland integration freezes this host; the satellite is spawned standalone instead.
      extraConfig = lib.mkAfter ''
        xwayland-satellite {
            off
        }
      '';
      settings = {
        environment.DISPLAY = ":0";
        switch-events.lid-open.spawn = ["${kbdBacklightMax}/bin/kbd-backlight-max"];
        _children =
          [
            {spawn-at-startup._args = ["${xwaylandSatellite}/bin/xwayland-satellite" ":0"];}
            {spawn-at-startup._args = ["${noctaliaBin}"];}
            {spawn-at-startup._args = ["${pkgs.gnome-keyring}/bin/gnome-keyring-daemon" "--start" "--components=secrets"];}
            {spawn-at-startup._args = ["${pkgs.ydotool}/bin/ydotoold"];}
            {spawn-at-startup._args = ["${pkgs.dbus}/bin/dbus-update-activation-environment" "--systemd" "WAYLAND_DISPLAY" "DISPLAY" "XDG_CURRENT_DESKTOP"];}
            {spawn-at-startup._args = ["${pkgs.gsettings-desktop-schemas}/bin/gsettings" "set" "org.gnome.desktop.interface" "color-scheme" "prefer-dark"];}
            {
              window-rule = {
                match._props.title = "^(Authentication Required|Authenticate|Open File|Save File|File Upload|Save As|Open|Choose.*|Select.*)$";
                open-floating = true;
                open-focused = true;
              };
            }
            {
              window-rule = {
                match._props.title = "^(Quick Access — 1Password)$";
                open-floating = true;
                open-focused = true;
              };
            }
            {
              window-rule = {
                match._props."app-id" = "(?i)^(1password|com\\.onepassword\\.1Password)$";
                open-floating = true;
                open-focused = true;
              };
            }
            {
              window-rule = {
                match._props.title = "^(Picture-in-Picture)$";
                open-floating = true;
              };
            }
            {
              window-rule = {
                match._props."app-id" = "dev.noctalia.Noctalia";
                open-floating = true;
                default-column-width.fixed = 1080;
                default-window-height.fixed = 920;
              };
            }
            {
              window-rule = {
                match._props."app-id" = "^librewolf$";
                open-maximized = true;
              };
            }
            {
              layer-rule = {
                match._props.namespace = "^(noctalia|noctalia-.*)$";
                background-effect.blur = true;
              };
            }
            {
              layer-rule = {
                match._props.namespace = "^(noctalia-bar-.*|noctalia-panel-click-shield)$";
                background-effect.blur = false;
              };
            }
          ]
          ++ optionals onepasswordCfg.enable [
            {spawn-at-startup._args = ["${onepasswordCfg.wrapper}/bin/1password-gui-wrapper" "--silent"];}
          ]
          ++ optionals config.heywoodlh.home.librewolf.enable [
            {spawn-at-startup._args = ["${pkgs.xdg-utils}/bin/xdg-settings" "set" "default-web-browser" "librewolf.desktop"];}
          ];
        input = {
          keyboard.xkb.options = "caps:super";
          touchpad = {
            tap = {};
            drag = false;
            natural-scroll = {};
            dwt = {};
          };
        };
        cursor = {
          hide-after-inactive-ms = 3000;
          hide-when-typing = {};
        };
        gestures = {
          hot-corners.off = {};
        };
        layout = {
          gaps = 5;
          struts = {
            left = 5;
            right = 5;
            top = 5;
            bottom = 5;
          };
          center-focused-column = "never";
          preset-column-widths._children = [
            {proportion = 0.33333;}
            {proportion = 0.5;}
            {proportion = 0.66667;}
          ];
          default-column-width.proportion = 0.5;
          focus-ring = {
            width = 2;
            active-color = "#88c0d0";
            inactive-color = "#4c566a";
          };
        };
        prefer-no-csd = {};
        hotkey-overlay.skip-at-startup = {};
        screenshot-path = "~/Pictures/screenshots/%Y-%m-%d-%H%M%S.png";
        binds =
          {
            "Super+Return" = {spawn-sh = "cd \"$HOME\" && exec ${pkgs.foot}/bin/foot -e ${myPkgs.tmux}/bin/tmux new-session";};
            "Super+O" = {toggle-overview = {};};
            "Super+Q" = {close-window = {};};
            "Ctrl+Alt+T" = {spawn-sh = "cd \"$HOME\" && exec ${pkgs.foot}/bin/foot -e ${myPkgs.tmux}/bin/tmux new-session";};
            "Ctrl+grave" = {spawn = ["${ghosttyQuickTerminal}/bin/ghostty-quick-terminal.sh"];};
            "Ctrl+Super+Space" = {spawn = ["${pkgs.emote}/bin/emote"];};
            "Super+Space" = {spawn-sh = "${noctaliaMsg} panel-toggle launcher";};
            "Super+S" = {spawn-sh = "${noctaliaMsg} panel-toggle control-center";};
            "Super+K" = {spawn-sh = "${noctaliaMsg} panel-toggle control-center";};
            "Super+comma" = {spawn-sh = "${noctaliaMsg} settings-toggle";};
            "XF86AudioLowerVolume" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} volume-down";
            };
            "XF86AudioRaiseVolume" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} volume-up";
            };
            "XF86AudioMute" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} volume-mute";
            };
            "Ctrl+Shift+Space" = {spawn-sh = "${noctaliaMsg} media toggle";};
            "Ctrl+Shift+N" = {spawn-sh = "${noctaliaMsg} media next";};
            "Ctrl+Shift+P" = {spawn-sh = "${noctaliaMsg} media previous";};
            "XF86MonBrightnessUp" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} brightness-up";
            };
            "XF86MonBrightnessDown" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} brightness-down";
            };
            "XF86KbdBrightnessUp" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} keyboard-backlight-up";
            };
            "XF86KbdBrightnessDown" = {
              _props.allow-when-locked = true;
              spawn-sh = "${noctaliaMsg} keyboard-backlight-down";
            };
            "Super+Shift+S" = {spawn = ["${screenshotScript}/bin/screenshot.sh"];};
            "Ctrl+Shift+B" = {spawn = ["${battpopScript}/bin/battpop.sh"];};
            "Super+Tab" = {spawn-sh = "${noctaliaMsg} window-switcher hold";};
            "Super+Shift+Tab" = {spawn-sh = "${noctaliaMsg} window-switcher hold reverse";};
            "Ctrl+Shift+E" = {quit = {};};
            "Ctrl+Shift+D" = {spawn-sh = "${pkgs.libnotify}/bin/notify-send \"$(date +%T)\"";};
            "Ctrl+Super+H" = {spawn = ["${keybindHelper}/bin/keybind-helper.sh"];};
            "Super+V" = {toggle-window-floating = {};};
            "Super+F" = {fullscreen-window = {};};
            "Super+backslash" = {switch-preset-column-width = {};};
            "Super+Left" = {focus-column-left = {};};
            "Super+Right" = {focus-column-right = {};};
            "Super+Up" = {focus-window-up = {};};
            "Super+Down" = {focus-window-down = {};};
            "Super+1" = {focus-workspace = 1;};
            "Super+2" = {focus-workspace = 2;};
            "Super+3" = {focus-workspace = 3;};
            "Super+4" = {focus-workspace = 4;};
            "Ctrl+Shift+1" = {move-column-to-workspace = 1;};
            "Ctrl+Shift+2" = {move-column-to-workspace = 2;};
            "Ctrl+Shift+3" = {move-column-to-workspace = 3;};
            "Ctrl+Shift+4" = {move-column-to-workspace = 4;};
            "Super+bracketleft" = {focus-column-left-or-last = {};};
            "Super+bracketright" = {focus-column-right-or-first = {};};
            "Super+Page_Up" = {focus-workspace-up = {};};
            "Super+Page_Down" = {focus-workspace-down = {};};
            "Ctrl+Shift+bracketleft" = {focus-monitor-left = {};};
            "Ctrl+Shift+bracketright" = {focus-monitor-right = {};};
            "Ctrl+Alt+Left" = {move-column-left = {};};
            "Ctrl+Alt+Right" = {move-column-right = {};};
            "Ctrl+Alt+Up" = {move-window-up = {};};
            "Ctrl+Alt+Down" = {move-window-down = {};};
          }
          // optionalAttrs config.heywoodlh.home.noctalia.lockScreen {
            "Super+L" = {spawn-sh = "${lockCmd}";};
          }
          // optionalAttrs onepasswordCfg.enable {
            # a toggle must fire once per press, not repeat while the chord is held
            "Ctrl+Super+S" = {
              spawn = ["${onepasswordToggle}/bin/1password-quick-access.sh"];
              _props.repeat = false;
            };
          };
      };
    };

    programs.foot.enable = true;
  };
}
