{
  pkgs,
  config,
  lib,
  vidhanix,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.gaming;
  system = pkgs.stdenv.hostPlatform.system;
  protonArch =
    if system == "aarch64-linux"
    then "aarch64"
    else "x86_64";
  cachyosArch =
    if system == "aarch64-linux"
    then "arm64"
    else "x86_64";
  fexFetcher = pkgs.writeShellScriptBin "fex-fetch.sh" ''
    if [[ ! -e $HOME/.fex-emu/RootFS/Ubuntu_24_04.sqsh ]]
    then
      ${pkgs.libnotify}/bin/notify-send "Downloading rootfs for Steam"
      ${pkgs.fex}/bin/FEXRootFSFetcher --distro-name "ubuntu" --distro-version "24.04" -y -x
    else
      ${pkgs.libnotify}/bin/notify-send "FEX rootfs for Steam already downloaded at $HOME/.fex-emu/RootFS/Ubuntu_24_04.sqsh"
    fi
  '';
  get-custom-proton = pkgs.writeShellScriptBin "proton-custom.sh" ''
    export PATH="${pkgs.coreutils}/bin:${pkgs.curl}/bin:${pkgs.gnutar}/bin:${pkgs.gzip}/bin:${pkgs.xz}/bin:${pkgs.jq}/bin:$PATH"
    if [[ -z "$1" ]]
    then
      echo proton-cachyos usage: $0 "CachyOS/proton-cachyos"
      echo glorious-eggroll usage: $0 "GloriousEggroll/proton-ge-custom"
      exit 0
    else
      target="$1"
    fi

    if [[ "$target" != "CachyOS/proton-cachyos" ]] && [[ "$target" != "GloriousEggroll/proton-ge-custom" ]]
    then
      echo ERROR: must provide valid proton target
      echo proton-cachyos usage: $0 "CachyOS/proton-cachyos"
      echo glorious-eggroll usage: $0 "GloriousEggroll/proton-ge-custom"
      exit 0
    fi

    if [[ "$target" == "CachyOS/proton-cachyos" ]]
    then
      # https://github.com/CachyOS/proton-cachyos/releases/download/cachyos-10.0-20260324-slr/proton-cachyos-10.0-20260324-slr-x86_64.tar.xz
      suffix="slr-${cachyosArch}.tar.xz"
      shasum_suffix="slr-${cachyosArch}.sha512sum"
    fi

    if [[ "$target" == "GloriousEggroll/proton-ge-custom" ]]
    then
      # https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton11-14/GE-Proton11-14-x86_64.tar.gz
      suffix="-${protonArch}.tar.gz"
      shasum_suffix="-${protonArch}.sha512sum"
    fi

    STEAM_DIR="$HOME/.steam/root/compatibilitytools.d"
    release_json=$(curl -s https://api.github.com/repos/$target/releases/latest)
    release_tag=$(echo "$release_json" | jq -r '.tag_name')
    tarball_url=$(echo "$release_json" | grep browser_download_url | cut -d\" -f4 | grep -- "$suffix")
    tarball_name=$(basename "$tarball_url")
    if [[ -d "$STEAM_DIR/''${tarball_name%.tar.*}" ]]
    then
      echo "Latest $target $release_tag already downloaded."
    else
      set -ex
      # make temp working directory
      rm -rf /tmp/proton-custom
      mkdir /tmp/proton-custom
      cd /tmp/proton-custom

      # download tarball
      curl -# -L $tarball_url -o $tarball_name --no-progress-meter

      # download checksum
      checksum_url=$(echo "$release_json" | grep browser_download_url | cut -d\" -f4 | grep -- "$shasum_suffix")
      checksum_name=$(basename "$checksum_url")
      curl -# -L $checksum_url -o $checksum_name --no-progress-meter

      # check tarball with checksum
      sha512sum -c $checksum_name
      # if result is ok, continue

      # make steam directory if it does not exist
      mkdir -p "$STEAM_DIR"

      # extract proton tarball to steam directory
      tar -xf $tarball_name -C "$STEAM_DIR"
    fi
  '';
  kill-eso-launcher = pkgs.writeShellScriptBin "kill-eso-launcher.sh" ''
    # Elder Scrolls Online launcher tanks FPS when running in background for some reason
    # Set following launch options
    # MANGOHUD_CONFIG="no_display,fps_limit=60,fps_limit_method=early" mangohud %command% & /run/current-system/sw/bin/kill-eso-launcher.sh
    while true
    do
      # Only kill launcher if ESO is running
      if pgrep -f "eso64.exe"
      then
        pkill -9 CrBrowserMain && exit 0
      else
        sleep 5
      fi
    done
  '';
  # decky-loader patches for NixOS compatibility:
  # helpers.py: get_system_pythonpaths() calls bare "python3" with env={}, not found on NixOS
  decky-loader-patched = pkgs.jovianPackages.decky-loader.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace backend/decky_loader/helpers.py \
          --replace-fail \
            '"python3" if is_linux_or_mac else "python"' \
            '"${pkgs.python3}/bin/python3" if is_linux_or_mac else "python"'
      '';
  });
  soulFrameAutoFill = pkgs.writeShellScriptBin "soulframe-autofill.sh" ''
    PASSFILE="$HOME/.local/share/soulframe.txt"
    POSFILE="$HOME/.local/share/soulframe-pos.txt"

    if [[ "$1" == "--setup" ]]; then
      echo "Find the pixel coordinates of the SoulFrame password field."
      echo "Tip: run 'spectacle -r' and hover over the field — it shows live coordinates."
      read -rp "X: " click_x
      read -rp "Y: " click_y
      echo "$click_x $click_y" > "$POSFILE"
      echo "Saved password field position: $click_x $click_y"
      exit 0
    fi

    if [[ ! -e "$PASSFILE" ]]; then
      echo "$PASSFILE does not exist. Exiting."
      exit 1
    fi
    if [[ ! -e "$POSFILE" ]]; then
      echo "No position saved. Run: soulframe-autofill.sh --setup"
      exit 1
    fi

    SF_PASS="$(cat $PASSFILE)"
    click_x=$(awk '{print $1}' "$POSFILE")
    click_y=$(awk '{print $2}' "$POSFILE")

    export WAYLAND_DISPLAY=wayland-0
    TMPIMG=$(mktemp /tmp/sf_check.XXXXXX.png)
    trap 'rm -f "$TMPIMG"' EXIT

    wait_for_login_screen() {
      while true; do
        WAYLAND_DISPLAY=wayland-0 ${pkgs.kdePackages.spectacle}/bin/spectacle -b -f -o "$TMPIMG" 2>/dev/null
        ${pkgs.imagemagick}/bin/magick "$TMPIMG" -gravity SouthEast -crop 35%x35%+0+0 +repage "$TMPIMG" 2>/dev/null
        if ${pkgs.tesseract}/bin/tesseract "$TMPIMG" stdout 2>/dev/null | grep -qiE "forgot|sign up|signup"; then
          return 0
        fi
        sleep 5
        echo "$(date) Waiting for login screen..."
      done
    }

    while true; do
      until pgrep -f "Soulframe.x64.exe" > /dev/null 2>&1; do
        sleep 2
        echo "Waiting for SoulFrame to launch..."
      done

      wait_for_login_screen

      echo "Login screen detected — clicking password field and typing password..."
      ${pkgs.ydotool}/bin/ydotool mousemove --absolute -x "$click_x" -y "$click_y"
      ${pkgs.ydotool}/bin/ydotool click 0xC0
      sleep 0.5
      ${pkgs.ydotool}/bin/ydotool type --key-delay=50 "$SF_PASS"
      ${pkgs.ydotool}/bin/ydotool key Return

      echo "Done. Exiting."
      exit 0
    done
  '';
in {
  options.heywoodlh.nixos.gaming = {
    enable = mkOption {
      default = false;
      description = ''
        Enable heywoodlh gaming configuration.
      '';
      type = types.bool;
    };
    user = mkOption {
      default = "heywoodlh";
      description = ''
        User for heywoodlh configuration.
      '';
      type = types.str;
    };
    console = mkOption {
      default = false;
      description = ''
        Enable heywoodlh dedicated console-like gaming configuration.
      '';
      type = types.bool;
    };
    soulframe = mkOption {
      default = false;
      description = ''
        Enable tooling around SoulFrame as a non-Steam game.
      '';
      type = types.bool;
    };
    soloist = mkOption {
      default = false;
      description = ''
        Allow LAN clients to reach the Spotify Soloist Connect port.
      '';
      type = types.bool;
    };
  };

  config = mkIf cfg.enable {
    nixpkgs.overlays = lib.mkAfter [
      (_final: prev: {
        steam = prev.steam.override {extraArgs = "-dev";};
      })
    ];

    programs.steam = {
      enable = true;
      # mkDefault so jovian.steam's own package wins on Jovian hosts
      package = mkDefault (
        if (system == "aarch64-linux")
        then vidhanix.packages.${system}.muvm-steam
        else pkgs.steam
      );
      protontricks.enable = system == "x86_64-linux";
      localNetworkGameTransfers.openFirewall = true;
    };

    heywoodlh = mkMerge [
      {
        nixos.spotify-soloist.enable = cfg.soloist;
        nixos.tailscaleAcceptDns = true;
      }
      (mkIf cfg.console {
        server = true;
        nixos = {
          kde.enable = true;
          sunshine.enable = true;
          nvidia-patch = true;
          portmaster.enable = lib.mkForce false;
          cachyos-kernel.kernel = "linuxPackages-cachyos-bore-zen4";
          scrutiny = {
            enable = true;
            port = 3050;
            ntfy = "ntfy://ntfy.barn-banana.ts.net/monitoring";
          };
        };
      })
    ];

    programs.gamemode = {
      enable = true;
      enableRenice = true;
      settings = {
        general = {
          renice = 15;
          desiredgov = "performance";
          softrealtime = "auto";
          ioprio = 0;
        };
        # Requires Coolbits (set in nvidia-patch.nix) for GPU powermizer control.
        gpu = {
          apply_gpu_optimisations = "accept-responsibility";
          gpu_device = 0;
          nv_powermizer_mode = 1;
        };
      };
    };

    # Sched-ext scheduler tuned for interactive/foreground latency; the
    # cachyos kernel keeps SCHED_CLASS_EXT enabled specifically for this.
    services.scx-loader = lib.optionalAttrs (system == "x86_64-linux") {
      enable = true;
      config.default_sched = "scx_lavd";
    };

    environment.sessionVariables =
      {
        # Uses the already-loaded ntsync kernel module for Wine sync primitives
        # instead of esync/fsync; cheaper on the CPU under sync-heavy titles.
        PROTON_USE_NTSYNC = "1";
      }
      // lib.optionalAttrs (system == "x86_64-linux" && config.heywoodlh.nixos.nvidia-patch) {
        # Required by some titles for DLSS to activate under Proton.
        PROTON_ENABLE_NVAPI = "1";
      };

    # For performance, try these launch options
    # gamescope --filter nis -W 1920 -H 1080 -r 60 -- %command%
    programs.gamescope = {
      enable = true;
      capSysNice = true;
    };

    systemd.services.nvidia_oc = lib.optionalAttrs (pkgs.stdenv.hostPlatform.isx86_64) {
      enable = config.networking.hostName == "nixos-gaming";
      description = "NVIDIA Overclocking Service";
      after = ["network.target"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        # Get max power limit with `nvidia-smi -q | grep 'Max Power Limit'`
        ExecStart = "${pkgs.steam-run}/bin/steam-run ${pkgs.nvidia_oc}/bin/nvidia_oc set --index 0 --power-limit 330000 --freq-offset 300 --mem-offset 1500";
        User = "root";
        RemainAfterExit = true;
      };
    };

    environment.systemPackages = with pkgs;
      [
        dotnet-sdk # For games needing dotnet
        protonup-ng
        mangohud
        kill-eso-launcher
        sgdboop
        wl-clipboard
        tesseract
        heroic
      ]
      ++ lib.optionals (system == "x86_64-linux") [
        get-custom-proton
        umu-launcher
      ]
      ++ lib.optionals (system == "aarch64-linux") [
        fex
        fuse
        muvm
        squashfuse
        fexFetcher
      ]
      ++ lib.optionals (cfg.soulframe) [
        soulFrameAutoFill
      ];

    # FUSE required for FEX (FEX is part of muvm-steam)
    programs.fuse = lib.optionalAttrs (system == "aarch64-linux") {
      enable = true;
      userAllowOther = true;
    };

    hardware = {
      graphics = lib.optionalAttrs (system == "aarch64-linux") {
        enable32Bit = lib.mkForce false;
      };
      bluetooth.input = {
        General = {
          UserspaceHID = true;
          ClassicBondedOnly = false;
          LEAutoSecurity = false;
        };
      };
      steam-hardware.enable = true;
    };

    powerManagement.scsiLinkPolicy = "max_performance";

    boot = {
      # Recovers CPU throughput on affected microarchitectures at the cost of
      # Spectre/Meltdown-class mitigations; opt-in tradeoff, gated to the
      # dedicated console-like gaming configuration only.
      kernelParams = lib.mkIf cfg.console ["mitigations=off"];
      kernel.sysctl =
        {
          "vm.swappiness" = 150;
          "vm.vfs_cache_pressure" = 50;
          "vm.dirty_bytes" = 268435456;
          "vm.page-cluster" = 0;
          "vm.dirty_background_bytes" = 67108864;
          "vm.dirty_writeback_centisecs" = 1500;
          "kernel.nmi_watchdog" = 0;
          "kernel.unprivileged_userns_clone" = 1;
          "kernel.kptr_restrict" = 2;
          "net.core.netdev_max_backlog" = 4096;
          "fs.file-max" = 2097152;
        }
        // lib.optionalAttrs (system == "x86_64-linux") {
          # Split-lock detection single-threads the offending process on trap;
          # several Proton titles hit this constantly and stutter as a result.
          "kernel.split_lock_mitigate" = 0;
        }
        // lib.optionalAttrs (config.heywoodlh.nixos.cachyos-kernel.enable && lib.hasInfix "bore" config.heywoodlh.nixos.cachyos-kernel.kernel) {
          # Only valid when the selected cachyos kernel package is actually
          # built with CONFIG_SCHED_BORE (see cachyos-kernel.kernel above).
          "kernel.sched_bore" = "1";
        };
      extraModprobeConfig = ''
        blacklist sp5100_tco
      '';
      kernelModules =
        [
          "hid_microsoft" # Xbox One Elite 2 controller driver preferred by Steam
          "bfq"
          "ntsync"
          "uinput"
        ]
        ++ lib.optionals (system == "aarch64-linux") [
          "fuse"
        ];
    };

    # Input stuff for automation
    users.users.${cfg.user}.extraGroups = ["input"];

    services.udev = {
      extraRules = ''
        ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", \
            ATTR{queue/scheduler}="bfq"
        ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", \
            ATTR{queue/scheduler}="mq-deadline"
        ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/rotational}=="0", \
            ATTR{queue/scheduler}="none"
        ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", \
        ATTRS{id/bus}=="ata", RUN+="${pkgs.hdparm}/bin/hdparm -B 254 -S 0 /dev/%k"
      '';
      packages = [
        (pkgs.writeTextFile {
          name = "xbox-one-elite-2-udev-rules";
          text = ''KERNEL=="hidraw*", TAG+="uaccess"'';
          destination = "/etc/udev/rules.d/60-xbox-elite-2-hid.rules";
        })
        (pkgs.writeTextFile {
          name = "ntsync-udev-rules";
          text = ''KERNEL=="ntsync", MODE="0660", TAG+="uaccess"'';
          destination = "/etc/udev/rules.d/70-ntsync.rules";
        })
        (pkgs.writeTextFile {
          name = "uinput-udev-rules";
          text = ''KERNEL=="uinput", GROUP="input", MODE="0660"'';
          destination = "/etc/udev/rules.d/70-uinput.rules";
        })
      ];
    };

    # Taken from https://github.com/CachyOS/CachyOS-Settings/blob/9c123e743a9b99b4ca1fcacc187ae0f223fcf098/usr/bin/pci-latency
    systemd.services.pci-latency = {
      wantedBy = ["multi-user.target"];
      path = [pkgs.pciutils];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        Group = "root";
      };
      script = ''
        echo "Resetting the latency timer for all PCI devices..."
        setpci -v -s '*:*' latency_timer=20
        setpci -v -s '0:0' latency_timer=0

        echo "Setting latency timer for all sound cards..."
        setpci -v -d "*:*:04xx" latency_timer=80

        echo "Done setting PCI latencies!"
      '';
    };

    systemd.services.pci-latency-on-resume = {
      wantedBy = ["sleep.target"];
      before = ["sleep.target"];
      serviceConfig.User = "root";
      serviceConfig.Type = "oneshot";
      serviceConfig.RemainAfterExit = "yes";
      unitConfig.StopWhenUnneeded = "yes";
      path = [pkgs.coreutils pkgs.systemd];
      script = "exit 0";
      postStop = ''
        echo "Restarting pci-latency service..."
        systemctl restart pci-latency
        echo "Done restarting pci-latency service!"
      '';
    };

    home-manager.users.${cfg.user} = {
      home.activation.get-latest-proton = lib.optionalString (system == "x86_64-linux") ''
        # GloriousEggroll
        ${get-custom-proton}/bin/proton-custom.sh "GloriousEggroll/proton-ge-custom"
        # CachyOS proton
        ${get-custom-proton}/bin/proton-custom.sh "CachyOS/proton-cachyos"
      '';

      home.activation.flatpak = pkgs.lib.optionalString (system == "aarch64-linux") ''
        ${pkgs.flatpak}/bin/flatpak --user remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
        # Roblox
        ${pkgs.flatpak}/bin/flatpak --user install --noninteractive -y --or-update flathub org.vinegarhq.Sober
      '';

      heywoodlh.home = mkMerge [
        {spotify-soloist.enable = true;}
        (mkIf cfg.console {
          keyring.autoUnlock = true;
          autostart = [
            {
              name = "Steam";
              command = "steam -start steam://open/bigpicture";
            }
          ];
        })
      ];

      # xdg-autostart turns the Steam entry above into app-Steam@autostart.service.
      home.file = mkIf cfg.console {
        ".config/systemd/user/app-Steam@autostart.service.d/override.conf".text = ''
          [Service]
          ExecStop=${config.programs.steam.package}/bin/steam -shutdown
          TimeoutStopSec=120
          KillMode=mixed
          SendSIGKILL=no
        '';
      };

      systemd.user.services.ydotoold = {
        Unit = {
          Description = "ydotool daemon";
          After = ["graphical-session.target"];
        };
        Service = {
          ExecStart = "${pkgs.ydotool}/bin/ydotoold";
          Restart = "always";
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
      };
    };

    # Use Decky loader if Gamescope is enabled for Steam Deck like UX
    # Requires enabling CEF remote debugging on the Developer menu settings to work.
    jovian.decky-loader = lib.mkIf (system == "x86_64-linux") {
      enable = true;
      user = "decky";
      package = decky-loader-patched;
      extraPackages = with pkgs; [
        power-profiles-daemon
        inotify-tools
        libpulseaudio
        coreutils
        gamescope
        gamemode
        mangohud
        pciutils
        systemd
        gnugrep
        python3
        gnused
        procps
        gawk
        file
      ];
      extraPythonPackages = pythonPkgs:
        with pythonPkgs; [
          click
        ];
    };

    services.pipewire = {
      extraConfig = {
        pipewire."92-low-latency" = {
          "context.properties" = {
            "default.clock.rate" = 48000;
            "default.clock.quantum" = 512;
            "default.clock.min-quantum" = 256;
            "default.clock.max-quantum" = 1024;
          };
        };
      };
    };

    # vm.swappiness=150 is a CachyOS tuning for zram; without zram the OOM
    # killer fires under memory pressure instead of compressing pages.
    zramSwap = {
      enable = true;
      algorithm = "lz4";
      memoryPercent = 50;
    };
  };
}
