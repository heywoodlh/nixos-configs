{
  config,
  pkgs,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.noctalia;
  lockTimeout = 900;
  screenOffTimeout = 1200;
  screenOffAction =
    if cfg.screenOffCommand != null
    then "command"
    else "screen_off";
  # Noctalia's state file wins over the declarative settings, so reconcile the keys we own.
  reconcile = builtins.toJSON {
    lockscreen = {
      enabled = cfg.lockScreen;
      lock_before_suspend = cfg.lockScreen;
    };
    behaviors = {
      lock = {
        enabled = cfg.lockScreen && cfg.idleLock;
        timeout = lockTimeout;
        action = "lock";
      };
      screen-off =
        {
          enabled = cfg.idleScreenOff;
          timeout = screenOffTimeout;
          action = screenOffAction;
        }
        // optionalAttrs (cfg.screenOffCommand != null) {
          command = cfg.screenOffCommand;
          resume_command = cfg.screenOffResumeCommand;
        };
    };
  };
  lockAvatar = pkgs.runCommand "lock-avatar.png" {nativeBuildInputs = [pkgs.imagemagick];} ''
    magick ${config.home.file.".face".source} -resize 256x256^ -gravity center -extent 256x256 \
      \( +clone -fill black -colorize 100 -fill white -draw "circle 128,128 128,0" \) \
      -alpha off -compose CopyOpacity -composite $out
  '';
  noctaliaResetLockLayout = pkgs.writers.writePython3 "noctalia-reset-lock-layout" {libraries = [pkgs.python3Packages.tomlkit];} ''
    import json
    import sys

    import tomlkit

    path = sys.argv[1]
    want = json.loads(sys.argv[2])

    with open(path) as f:
        doc = tomlkit.parse(f.read())

    changed = False


    def table(parent, key):
        if key not in parent:
            parent[key] = tomlkit.table()
        return parent[key]


    def set_key(parent, key, value):
        global changed
        if parent.get(key) != value:
            parent[key] = value
            changed = True


    if "lockscreen_widgets" in doc:
        del doc["lockscreen_widgets"]
        changed = True

    lockscreen = table(doc, "lockscreen")
    for key, value in want["lockscreen"].items():
        set_key(lockscreen, key, value)

    behavior = table(table(doc, "idle"), "behavior")
    for name, values in want["behaviors"].items():
        entry = table(behavior, name)
        for key, value in values.items():
            set_key(entry, key, value)

    if changed:
        with open(path, "w") as f:
            f.write(tomlkit.dumps(doc))
  '';
  lockWidget = type: cx: cy: boxWidth: boxHeight: settings: {
    inherit type cx cy settings;
    output = "";
    placement_width = 1920.0;
    placement_height = 1080.0;
    box_width = boxWidth;
    box_height = boxHeight;
  };
  lockText = {
    background = false;
    color = "#ffffff";
    font_family = "Noto Sans";
    shadow = false;
  };
  lockLoginBox = output: {
    name = "lockscreen-login-box@${output}";
    value = {
      type = "login_box";
      inherit output;
      cx = 960.0;
      cy = 967.0;
      placement_width = 1920.0;
      placement_height = 1080.0;
      box_width = 260.0;
      settings = {
        layout = "compact";
        show_login_button = false;
        show_password_reveal = false;
        show_keyboard_layout = false;
        center_password_text = true;
        background_opacity = 0.0;
        input_opacity = 0.35;
        input_radius = 10.0;
      };
    };
  };
in {
  options.heywoodlh.home.noctalia = {
    enable = mkOption {
      default = false;
      description = ''
        Enable the Noctalia shell: bar, launcher, lock screen and idle handling.
      '';
      type = types.bool;
    };
    lockScreen = mkOption {
      default = true;
      description = "Enable the Noctalia lock screen, idle auto-lock and lock keybind.";
      type = types.bool;
    };
    idleLock = mkOption {
      default = true;
      description = "Lock the screen after Noctalia's idle timeout.";
      type = types.bool;
    };
    idleScreenOff = mkOption {
      default = true;
      description = "Blank the display after Noctalia's idle screen-off timeout.";
      type = types.bool;
    };
    screenOffCommand = mkOption {
      default = null;
      description = ''
        Command that powers the display off when idle. Set it on a compositor without
        wlr-output-power-management; the screen-off behavior then runs it instead of the
        native action.
      '';
      type = types.nullOr types.str;
    };
    screenOffResumeCommand = mkOption {
      default = null;
      description = ''
        Command that restores display power when activity resumes.
      '';
      type = types.nullOr types.str;
    };
    hotkeyCommand = mkOption {
      default = "";
      description = ''
        Command the bar's hotkeys widget runs to show the compositor's keybind cheatsheet.
      '';
      type = types.str;
    };
    plugins = mkOption {
      default = [];
      description = ''
        Extra Noctalia plugins to enable, as `<author>/<plugin>` ids. These are
        combined with the plugins the module always enables.
      '';
      type = types.listOf types.str;
    };
    runtime = mkOption {
      default = config.programs.noctalia.package;
      defaultText = literalExpression "config.programs.noctalia.package";
      description = ''
        Noctalia package the session starts and calls over IPC.
      '';
      type = types.package;
    };
    fingerprint = mkOption {
      default = false;
      description = ''
        Show fingerprint unlock on the Noctalia lock screen.
      '';
      type = types.bool;
    };
    batteryWidget = mkOption {
      default = false;
      description = ''
        Show the battery widget in the Noctalia bar.
      '';
      type = types.bool;
    };
    lockLabel = mkOption {
      default = "heywoodlh";
      description = ''
        Label shown under the Noctalia lock screen clock.
      '';
      type = types.str;
    };
  };

  config = mkIf cfg.enable {
    home.activation.noctaliaResetLockLayout = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [ -f "${config.xdg.stateHome}/noctalia/settings.toml" ]; then
        run ${noctaliaResetLockLayout} "${config.xdg.stateHome}/noctalia/settings.toml" ${escapeShellArg reconcile}
      fi
    '';

    programs.noctalia = {
      enable = true;
      extraPackages = [pkgs.wl-mirror];
      settings = {
        shell = {
          polkit_agent = true;
          setup_wizard_enabled = false;
          telemetry_enabled = false;
          panel = {
            launcher_placement = "floating";
            launcher_position = "center";
            transparency_mode = "glass";
          };
          launcher = {
            layout = "simple";
            categories = false;
            show_app_origin_indicator = false;
            providers.calculator.global = false;
          };
        };
        notification.enable_daemon = true;
        plugins.enabled = ["elijaharch/wl-screen-mirror"] ++ cfg.plugins;
        lockscreen = {
          enabled = cfg.lockScreen;
          lock_before_suspend = cfg.lockScreen;
          fingerprint = cfg.fingerprint;
          transition = [];
          blur_intensity = 0.5;
          tint_intensity = 0.1;
        };
        lockscreen_widgets = {
          enabled = true;
          widget =
            {
              date = lockWidget "clock" 960.0 97.0 300.0 32.0 (lockText
                // {
                  format = "{:%A %-d %B}";
                  center_text = true;
                });
              time = lockWidget "clock" 960.0 222.0 480.0 150.0 (lockText
                // {
                  format = "{:%-I:%M}";
                  center_text = true;
                });
              name = lockWidget "label" 960.0 805.0 300.0 26.0 (lockText // {title = cfg.lockLabel;});
            }
            // optionalAttrs (config.home.file ? ".face") {
              avatar = lockWidget "sticker" 960.0 713.0 72.0 72.0 {
                image_path = "${lockAvatar}";
                background = false;
              };
            }
            // listToAttrs (map lockLoginBox ["eDP-1" "eDP-2" "DP-1" "DP-2" "DP-3" "DP-4" "HDMI-A-1" "HDMI-A-2"]);
        };
        idle = {
          behavior_order = ["lock" "screen-off"];
          behavior = {
            lock = {
              enabled = cfg.lockScreen && cfg.idleLock;
              timeout = lockTimeout;
              action = "lock";
            };
            screen-off =
              {
                enabled = cfg.idleScreenOff;
                timeout = screenOffTimeout;
                action = screenOffAction;
              }
              // optionalAttrs (cfg.screenOffCommand != null) {
                command = cfg.screenOffCommand;
                resume_command = cfg.screenOffResumeCommand;
              };
          };
        };
        hooks.session_locked =
          [
            "${pkgs.playerctl}/bin/playerctl --all-players pause"
          ]
          ++ optionals config.heywoodlh.home.onepassword.enable [
            "${config.heywoodlh.home.onepassword.wrapper}/bin/1password-gui-wrapper --lock"
          ];
        widget = {
          launcher = {
            custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/256x256/apps/nix-snowflake-white.png";
            capsule = false;
            scale = 1.3;
          };
          workspaces = {
            capsule = false;
            focused_color = "#81a1c1";
            occupied_color = "#57627a";
            empty_color = "#57627a";
            active_pill_size = 1.6;
            inactive_pill_size = 1.6;
            pill_scale = 1.0;
          };
          clock = {
            format = "{:%a %d %b %H:%M}";
            custom_label = "󰥔";
            actions.left = "panel-toggle control-center notifications";
          };
          more = {
            type = "custom_button";
            glyph = "dots";
            tooltip = "Control Center";
            actions.left = "panel-toggle control-center";
          };
          hotkeys = {
            type = "custom_button";
            glyph = "keyboard";
            tooltip = "Show hotkeys";
            actions.left = cfg.hotkeyCommand;
          };
          notifications.hide_when_no_unread = true;
          volume.show_label = false;
          network.show_label = false;
          cpu = {
            type = "sysmon";
            stat = "cpu_usage";
            visualization = "none";
          };
          memory = {
            type = "sysmon";
            stat = "ram_used";
            visualization = "none";
          };
          battery.enabled = cfg.batteryWidget;
        };
        bar.main = {
          position = "top";
          thickness = 32;
          background_opacity = 0.0;
          margin_ends = 0;
          margin_edge = 0;
          radius = 0;
          concave_edge_corners = false;
          shadow = false;
          compositor_blur = false;
          padding = 8;
          widget_spacing = 7;
          font_family = "JetBrainsMono Nerd Font";
          font_weight = 700;
          color = "#eceff4";
          capsule = true;
          capsule_fill = "#57627a";
          capsule_radius = 4.0;
          capsule_thickness = 0.66;
          capsule_padding = 8;
          start = ["launcher" "workspaces"];
          center = [];
          end = ["group:more" "caffeine" "battery" "network" "hotkeys" "clock"];
          capsule_group = [
            {
              id = "more";
              members = ["more" "tray" "notifications" "volume" "bluetooth" "cpu" "memory"];
              fill = "#57627a";
              radius = 4.0;
              padding = 8.0;
              accordion = true;
              accordion_direction = "start";
            }
          ];
        };
      };
    };
  };
}
