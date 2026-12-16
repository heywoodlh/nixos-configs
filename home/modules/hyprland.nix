{
  config,
  pkgs,
  nixpkgs-stable,
  lib,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.hyprland;
  pkgs-stable = import nixpkgs-stable {
    system = pkgs.stdenv.hostPlatform.system;
    config = {
      allowUnfree = true;
    };
  };
  onepasswordCfg = config.heywoodlh.home.onepassword;
  noctaliaCfg = config.heywoodlh.home.noctalia;
  homeDir = config.home.homeDirectory;
  noctaliaBin = "${config.programs.noctalia.package}/bin/noctalia";
  noctaliaMsg = "${noctaliaBin} msg";
  dmenu = "${noctaliaBin} dmenu";
  onepasswordToggle = pkgs.writeShellScriptBin "1password-toggle.sh" ''
    # Check if 1password is running
    ps aux | grep -i 1password | grep -iq silent || ${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --silent --ozone-platform-hint=wayland

    # Open 1password quick access
    ${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --quick-access
  '';
  lockCmd = "${noctaliaMsg} session lock";
  screenshotScript = pkgs.writeShellScriptBin "screenshot.sh" ''
    screenshot_path="${homeDir}/Downloads/screenshot.png"
    archive_dir="${homeDir}/Pictures/screenshots/$(${pkgs.hostname}/bin/hostname)"
    ${pkgs.coreutils}/bin/mkdir -p "$archive_dir"
    ${pkgs.grim}/bin/grim -g "$(${pkgs.slurp}/bin/slurp -d)" - \
      | ${pkgs.coreutils}/bin/tee "$screenshot_path" "$archive_dir/$(${pkgs.coreutils}/bin/date +%Y-%m-%d-%H:%M:%S).png" \
      | ${pkgs.wl-clipboard}/bin/wl-copy
  '';
  screenrecordScript = pkgs.writeShellScriptBin "screenrecord.sh" ''
    mkdir -p "${homeDir}/Videos"
    filename="${homeDir}/Videos/$(date +%Y-%m-%d_%H-%M-%S).mp4"
    ${pkgs-stable.wf-recorder}/bin/wf-recorder -g "$(${pkgs-stable.slurp}/bin/slurp)" -t -f $filename
    [[ -e $filename ]] && ${pkgs.libnotify}/bin/notify-send "Screenrecord" "Saved to $filename"
  '';
  screenrecordKillScript = pkgs.writeShellScriptBin "screenrecord-kill.sh" ''
    killall -SIGINT wf-recorder
  '';
  battpopScript = pkgs.writeShellScriptBin "battpop.sh" ''
    ${pkgs.libnotify}/bin/notify-send $(${pkgs.acpi}/bin/acpi -b | grep -Eo [0-9]+% | ${pkgs.coreutils}/bin/head -1)
  '';
  monitorsScript = pkgs.writeShellScriptBin "monitors.sh" ''
    # Hyprland
    # Script to select monitor and switch focus on it
    selection=$(hyprctl monitors -j | ${pkgs.jq}/bin/jq -r '.[] | select(.focused == false) | (.name + ": " + .description)' | ${dmenu} -p "Monitor" | ${pkgs.coreutils}/bin/cut -d':' -f1)
    hyprctl dispatch focusmonitor $selection
    ${pkgs.libnotify}/bin/notify-send "Monitor switched to $selection"
  '';
  keybindHelper = pkgs.writeShellScriptBin "keybind-helper.sh" ''
    HYPR_CONF="$HOME/.config/hypr/hyprland.conf"
    # extract the keybindings from hyprland.conf
    # format: "MOD + KEY<TAB>description<TAB>command"
    mapfile -t BINDINGS < <(grep '^bind=' "$HYPR_CONF" | \
        sed -e 's/  */ /g' -e 's/bind=//g' -e 's/, /,/g' -e 's/ # /,/' | \
        awk -F, '{cmd=""; for(i=3;i<NF;i++) cmd=cmd $(i) " "; printf "%s + %s\t%s\t%s\n", $1, $2, $NF, cmd}')
    CHOICE=$(printf '%s\n' "''${BINDINGS[@]}" | ${dmenu} -p "Hyprland Keybinds")
    # exit if no selection was made (e.g. user pressed ESC)
    [[ -z "$CHOICE" ]] && exit 0
    # extract cmd (3rd tab-separated field)
    CMD=$(echo "$CHOICE" | cut -f3 | sed 's/[[:space:]]*$//')
    # execute it if first word is exec else use hyprctl dispatch
    if [[ $CMD == exec* ]]; then
        eval "$CMD"
    else
        hyprctl dispatch "$CMD"
    fi
  '';
  lockAvatar = pkgs.runCommand "lock-avatar.png" {nativeBuildInputs = [pkgs.imagemagick];} ''
    magick ${config.home.file.".face".source} -resize 256x256^ -gravity center -extent 256x256 \
      \( +clone -alpha extract -fill black -colorize 100 -fill white -draw "circle 128,128 128,0" \) \
      -alpha off -compose CopyOpacity -composite $out
  '';
  noctaliaResetLockLayout = pkgs.writers.writePython3 "noctalia-reset-lock-layout" {libraries = [pkgs.python3Packages.tomlkit];} ''
    import sys

    import tomlkit

    path = sys.argv[1]
    with open(path) as f:
        doc = tomlkit.parse(f.read())
    if "lockscreen_widgets" in doc:
        del doc["lockscreen_widgets"]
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
        input_radius = 16.0;
      };
    };
  };
in {
  options = {
    heywoodlh.home.hyprland = mkOption {
      default = false;
      description = ''
        Enable heywoodlh hyprland configuration.
      '';
      type = types.bool;
    };
  };

  config = mkIf cfg {
    heywoodlh.home.onepassword.package = mkForce pkgs._1password-gui;
    heywoodlh.home.hyprland-windows-mode.enable = mkDefault true;
    home.packages = with pkgs;
      [
        acpi
        adwaita-icon-theme
        bluez
        brillo
        grim
        hyprmon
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
        xdg-desktop-portal-hyprland
        xdg-utils
        ydotool
      ]
      ++ [
        screenshotScript
        screenrecordScript
        screenrecordKillScript
        battpopScript
        monitorsScript
        keybindHelper
      ]
      ++ optionals (config.heywoodlh.home.onepassword.enable) [
        onepasswordToggle
      ];

    # Noctalia saves the lock screen layout to settings.toml, which would shadow config.toml
    home.activation.noctaliaResetLockLayout = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [ -f "${config.xdg.stateHome}/noctalia/settings.toml" ]; then
        run ${noctaliaResetLockLayout} "${config.xdg.stateHome}/noctalia/settings.toml"
      fi
    '';

    programs.noctalia = {
      enable = true;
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
          };
        };
        notification.enable_daemon = true;
        lockscreen = {
          enabled = true;
          lock_before_suspend = true;
          fingerprint = noctaliaCfg.fingerprint;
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
              name = lockWidget "label" 960.0 805.0 300.0 26.0 (lockText // {title = noctaliaCfg.lockLabel;});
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
              enabled = true;
              timeout = 900;
              action = "lock";
            };
            screen-off = {
              enabled = true;
              timeout = 1200;
              action = "screen_off";
            };
          };
        };
        hooks.session_locked =
          [
            "${pkgs.playerctl}/bin/playerctl --all-players pause"
          ]
          ++ optionals onepasswordCfg.enable [
            "${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --lock"
          ];
        plugins = {
          enabled = [
            "davemhammer/tailscale"
            "profidev/hypr-screen-mirror"
            "maddingo/hypr-layout-switcher"
          ];
          auto_update = "all";
        };
        plugin_settings."davemhammer/tailscale".notify_on_peer_change = false;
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
          battery.enabled = noctaliaCfg.batteryWidget;
          tailscale.type = "davemhammer/tailscale:status";
          screen-mirror.type = "profidev/hypr-screen-mirror:widget";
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
          end = ["group:more" "caffeine" "tailscale" "battery" "network" "clock"];
          capsule_group = [
            {
              id = "more";
              members = ["more" "tray" "notifications" "volume" "bluetooth" "cpu" "memory" "screen-mirror"];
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

    xdg.desktopEntries = {
      screenrecord = {
        name = "Screenrecord";
        genericName = "recorder";
        comment = "Interactively record screen";
        exec = "${screenrecordScript}/bin/screenrecord.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "nix-snowflake";
      };
      screenrecord-kill = {
        name = "Screenrecord (Kill)";
        genericName = "recorder-kill";
        comment = "Kill recording screen";
        exec = "${screenrecordKillScript}/bin/screenrecord-kill.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "nix-snowflake";
      };
      monitor-switch = {
        name = "Monitor switch focus";
        genericName = "monitors";
        comment = "Switch monitor focus";
        exec = "${monitorsScript}/bin/monitors.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "nix-snowflake";
      };
      keybind-helper = {
        name = "keybind-helper";
        genericName = "keybinds";
        comment = "Show Hyprland keybinds";
        exec = "${keybindHelper}/bin/keybind-helper.sh";
        terminal = false;
        type = "Application";
        categories = ["Utility"];
        icon = "nix-snowflake";
      };
    };

    # Hyprland
    wayland.windowManager.hyprland = {
      enable = true;
      package = pkgs.hyprland; # use nixpkgs-provided hyprland
      configType = "lua";
      extraConfig =
        ''
          -- Fix blurry X11 apps, hidpi
          hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
          hl.env("XCURSOR_SIZE", "24")

          hl.config({
            general = {
              no_focus_fallback = true,
              layout = "dwindle",
              gaps_in = 5,
              gaps_out = 10,
            },
            dwindle = {
              preserve_split = true,
            },
            master = {
              new_status = "master",
            },
          })

          for ws = 1, 4 do
            hl.workspace_rule({ workspace = tostring(ws), persistent = true })
          end

          -- Apps to start on login
          hl.on("hyprland.start", function()
            hl.exec_cmd("${pkgs.hyprland}/bin/hyprctl setcursor Adwaita 24")
            hl.exec_cmd("${pkgs.xdg-desktop-portal-hyprland}/libexec/xdg-desktop-portal-hyprland")
            hl.exec_cmd("${noctaliaBin}")
            hl.exec_cmd("${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --start --components=secrets")
            hl.exec_cmd("${pkgs.ydotool}/bin/ydotoold")

            -- DBUS
            hl.exec_cmd("${pkgs.dbus}/bin/dbus-update-activation-environment --systemd --all")
          end)

          -- Dark mode for apps
          hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")

          -- Start terminal in special workspace so I can toggle it
          hl.workspace_rule({
            workspace = "special:terminal",
            on_created_empty = "${config.heywoodlh.home.ghostty.package}/bin/ghostty --font-size=12",
          })

          hl.window_rule({
            name  = "special-terminal-whitelist",
            match = {
              workspace = "s[true]n[e:terminal]",
              class     = "negative:^(com.mitchellh.ghostty|1password|emote)$",
            },
            workspace = "previous silent",
          })

          hl.window_rule({
            name  = "ghostty",
            match = { class = "^(com.mitchellh.ghostty)$" },
          })

          -- Keep floating windows and dialogs on screen
          hl.window_rule({
            name  = "float-clamp",
            match = { float = true },
            max_size = "((monitor_w*0.9)) ((monitor_h*0.9))",
          })

          hl.window_rule({
            name  = "dialogs",
            match = { title = "^(Authentication Required|Authenticate|Open File|Save File|File Upload|Save As|Open|Choose.*|Select.*)$" },
            float = true,
            size = "((monitor_w*0.6)) ((monitor_h*0.7))",
            center = true,
          })

          -- Noctalia
          hl.window_rule({
            name  = "noctalia-settings",
            match = { class = "^(dev.noctalia.Noctalia)$" },
            float = true,
            size = { 1080, 920 },
          })

          hl.layer_rule({
            name = "noctalia-no-anim",
            match = {
              namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
            },
            no_anim = true,
          })

          hl.layer_rule({
            name = "noctalia-blur",
            match = {
              namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
            },
            ignore_alpha = 0.5,
            blur = true,
            blur_popups = true,
          })

          -- Animations
          hl.config({
            animations = {
              enabled = true,
            },
          })
          hl.curve("md3_standard",  { type = "bezier", points = { { 0.2,  0.0  }, { 0,    1.0  } } })
          hl.curve("md3_decel",     { type = "bezier", points = { { 0.05, 0.7  }, { 0.1,  1    } } })
          hl.curve("md3_accel",     { type = "bezier", points = { { 0.3,  0    }, { 0.8,  0.15 } } })
          hl.curve("overshot",      { type = "bezier", points = { { 0.05, 0.9  }, { 0.1,  1.05 } } })
          hl.curve("hyprnostretch", { type = "bezier", points = { { 0.05, 0.9  }, { 0.1,  1.0  } } })
          hl.curve("win10",         { type = "bezier", points = { { 0,    0    }, { 0,    1    } } })
          hl.curve("gnome",         { type = "bezier", points = { { 0,    0.85 }, { 0.3,  1    } } })
          hl.curve("funky",         { type = "bezier", points = { { 0.46, 0.35 }, { -0.2, 1.2  } } })
          hl.animation({ leaf = "windows",    enabled = true, speed = 2,         bezier = "overshot",  style = "slide" })
          hl.animation({ leaf = "border",     enabled = true, speed = 10,        bezier = "default" })
          hl.animation({ leaf = "fade",       enabled = true, speed = 0.0000001, bezier = "default" })
          hl.animation({ leaf = "workspaces", enabled = true, speed = 4,         bezier = "md3_decel", style = "slide" })

          hl.config({
            misc = {
              disable_hyprland_logo = true,
              disable_splash_rendering = true,
              -- suppress_portal_warnings = true,
            },
            ecosystem = {
              no_update_news = true,
              no_donation_nag = true,
            },
          })

          -- 1Password Quick Access
          hl.window_rule({
            name  = "1password-quick-access",
            match = { title = "^(Quick Access — 1Password)$" },
            float = true,
            stay_focused = true,
          })

          -- Firefox PiP
          hl.window_rule({
            name  = "firefox-pip",
            match = { title = "^(Picture-in-Picture)$" },
            move = "((monitor_w*0.68)) ((monitor_h*0.02))",
            float = true,
            opacity = "0.95 0.75",
            pin = true,
            keep_aspect_ratio = true,
          })

          -- Gestures
          hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

          hl.config({
            input = {
              touchpad = {
                natural_scroll = true,
                disable_while_typing = true,
              },
            },
          })

          -- Hide hardware cursor (0 = Disabled)
          hl.config({ cursor = { no_hardware_cursors = 0 } })

          -- General Keybindings
          local mainMod = "SUPER"
          -- Terminal
          hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("${pkgs.foot}/bin/foot"))
          hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd("${pkgs.foot}/bin/foot"))
          hl.bind("CTRL + grave", hl.dsp.workspace.toggle_special("terminal"))
          -- Emote picker
          hl.bind("CTRL + SUPER + Space", hl.dsp.exec_cmd("${pkgs.emote}/bin/emote"))
          -- Launcher
          hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("${noctaliaMsg} panel-toggle launcher"))
          hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("${noctaliaMsg} panel-toggle control-center"))
          hl.bind(mainMod .. " + K", hl.dsp.exec_cmd("${noctaliaMsg} panel-toggle control-center"))
          hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd("${noctaliaMsg} settings-toggle"))
          -- Lock screen
          hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("${lockCmd}"))
          -- Remap caps lock to super
          hl.config({ input = { kb_options = "caps:super" } })
          -- Audio
          hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("${noctaliaMsg} volume-down"), { locked = true, repeating = true })
          hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("${noctaliaMsg} volume-up"), { locked = true, repeating = true })
          hl.bind("XF86AudioMute", hl.dsp.exec_cmd("${noctaliaMsg} volume-mute"), { locked = true })
          hl.bind("CTRL + SHIFT + Space", hl.dsp.exec_cmd("${noctaliaMsg} media toggle"))
          hl.bind("CTRL + SHIFT + N", hl.dsp.exec_cmd("${noctaliaMsg} media next"))
          hl.bind("CTRL + SHIFT + P", hl.dsp.exec_cmd("${noctaliaMsg} media previous"))

          -- Backlight
          hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("${noctaliaMsg} brightness-up"), { locked = true, repeating = true })
          hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("${noctaliaMsg} brightness-down"), { locked = true, repeating = true })

          -- Productivity
          hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("${screenshotScript}/bin/screenshot.sh"))
          hl.bind("CTRL + SHIFT + B", hl.dsp.exec_cmd("${battpopScript}/bin/battpop.sh"))
          hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("${noctaliaMsg} window-switcher hold"))
          hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.exec_cmd("${noctaliaMsg} window-switcher hold reverse"))
          hl.bind("CTRL + SHIFT + E", hl.dsp.exit())
          hl.bind("CTRL + SHIFT + D", hl.dsp.exec_cmd("${pkgs.bash}/bin/bash -c '${pkgs.libnotify}/bin/notify-send $(date \"+%T\")'"))
          hl.bind("CTRL + SUPER + H", hl.dsp.exec_cmd("${keybindHelper}/bin/keybind-helper.sh"))

          -- Tiling
          hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
          hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
          hl.bind(mainMod .. " + backslash", hl.dsp.exec_cmd("${noctaliaMsg} plugin maddingo/hypr-layout-switcher:poller all cycle"))
          hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
          hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
          hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
          hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

          -- Navigation
          hl.bind(mainMod .. " + 1", hl.dsp.focus({ workspace = 1 }))
          hl.bind(mainMod .. " + 2", hl.dsp.focus({ workspace = 2 }))
          hl.bind(mainMod .. " + 3", hl.dsp.focus({ workspace = 3 }))
          hl.bind(mainMod .. " + 4", hl.dsp.focus({ workspace = 4 }))
          hl.bind("CTRL + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }))
          hl.bind("CTRL + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }))
          hl.bind("CTRL + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }))
          hl.bind("CTRL + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }))
          hl.bind(mainMod .. " + bracketleft", hl.dsp.focus({ workspace = "r-1" }))
          hl.bind(mainMod .. " + bracketright", hl.dsp.focus({ workspace = "r+1" }))
          hl.bind("CTRL + SHIFT + bracketleft", hl.dsp.focus({ monitor = "left" }))
          hl.bind("CTRL + SHIFT + bracketright", hl.dsp.focus({ monitor = "right" }))
          hl.bind("CTRL + ALT + left", hl.dsp.window.move({ direction = "left" }))
          hl.bind("CTRL + ALT + right", hl.dsp.window.move({ direction = "right" }))
          hl.bind("CTRL + ALT + up", hl.dsp.window.move({ direction = "up" }))
          hl.bind("CTRL + ALT + down", hl.dsp.window.move({ direction = "down" }))

          -- Keyboard-driven mouse
          hl.define_submap("cursor", function()
            -- Jump cursor to a position
            hl.bind("a", hl.dsp.exec_cmd("${pkgs.hyprland}/bin/hyprctl dispatch submap reset && ${pkgs.wl-kbptr}/bin/wl-kbptr && ${pkgs.hyprland}/bin/hyprctl dispatch submap cursor"))
            -- Cursor movement
            hl.bind("j", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer move 0 10"), { repeating = true })
            hl.bind("k", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer move 0 -10"), { repeating = true })
            hl.bind("l", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer move 10 0"), { repeating = true })
            hl.bind("h", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer move -10 0"), { repeating = true })
            -- Left button
            hl.bind("s", hl.dsp.exec_cmd("${pkgs.ydotool}/bin/ydotool click 0xC0"), { repeating = true })
            hl.bind("y", hl.dsp.exec_cmd("${pkgs.ydotool}/bin/ydotool click 0xC0"), { repeating = true })
            -- Middle button
            hl.bind("d", hl.dsp.exec_cmd("${pkgs.ydotool}/bin/ydotool click 0xC2"), { repeating = true })
            -- Right button
            hl.bind("f", hl.dsp.exec_cmd("${pkgs.ydotool}/bin/ydotool click 0xC1"), { repeating = true })
            hl.bind("u", hl.dsp.exec_cmd("${pkgs.ydotool}/bin/ydotool click 0xC1"), { repeating = true })
            -- Scroll up and down
            hl.bind("e", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer scroll 10 0"), { repeating = true })
            hl.bind("r", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer scroll -10 0"), { repeating = true })
            -- Scroll left and right
            hl.bind("t", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer scroll 0 -10"), { repeating = true })
            hl.bind("g", hl.dsp.exec_cmd("${pkgs.wlrctl}/bin/wlrctl pointer scroll 0 10"), { repeating = true })
            -- Exit cursor submap
            -- If you do not use cursor timeout or cursor:hide_on_key_press, you can delete its respective calls.
            hl.bind("escape", hl.dsp.exec_cmd("${pkgs.hyprland}/bin/hyprctl keyword cursor:inactive_timeout 3; ${pkgs.hyprland}/bin/hyprctl keyword cursor:hide_on_key_press true; ${pkgs.hyprland}/bin/hyprctl dispatch submap reset"))
          end)
          -- Entrypoint
          -- If you do not use cursor timeout or cursor:hide_on_key_press, you can delete its respective calls.
          hl.bind(mainMod .. " + G", hl.dsp.exec_cmd("${pkgs.hyprland}/bin/hyprctl keyword cursor:inactive_timeout 0; ${pkgs.hyprland}/bin/hyprctl keyword cursor:hide_on_key_press false; ${pkgs.hyprland}/bin/hyprctl dispatch submap cursor"))

          -- Cursor
          hl.config({ cursor = { inactive_timeout = 3 } })
        ''
        + optionalString (config.heywoodlh.home.onepassword.enable) ''
          hl.on("hyprland.start", function()
            hl.exec_cmd("${onepasswordCfg.wrapper}/bin/1password-gui-wrapper --silent")
          end)
          hl.bind("CTRL + SUPER + S", hl.dsp.exec_cmd("${onepasswordToggle}/bin/1password-toggle.sh"))
        ''
        + optionalString (config.heywoodlh.home.librewolf.enable) ''
          hl.on("hyprland.start", function()
            hl.exec_cmd("${pkgs.xdg-utils}/bin/xdg-settings set default-web-browser librewolf.desktop")
          end)
        '';
      xwayland = {
        enable = true;
      };
    };

    # Foot terminal for non-special workspaces
    programs.foot.enable = true;
  };
}
