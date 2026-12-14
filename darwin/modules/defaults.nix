{
  config,
  lib,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.defaults;
in {
  options.heywoodlh.defaults = {
    dock = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for the dock.";
      type = bool;
    };
    finder = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for Finder.";
      type = bool;
    };
    keyboard = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for the keyboard.";
      type = bool;
    };
    trackpad = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for trackpad.";
      type = bool;
    };
    interface = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for UI.";
      type = bool;
    };
    security = mkOption {
      default = true;
      description = "Enable heywoodlh defaults for security.";
      type = bool;
    };
  };
  config = mkIf cfg.enable {
    nix.settings = {
      auto-optimise-store = false; # Breaks things
    };

    homebrew = {
      enable = true;
      onActivation = {
        autoUpdate = true;
        upgrade = true;
        cleanup = "zap";
        extraFlags = [
          "--force-cleanup"
        ];
      };
    };

    heywoodlh.stylix = {
      enable = true;
      username = cfg.user.name;
    };
    heywoodlh.darwin = {
      linux-builder.enable = true;
      sketchybar.enable = true;
      yabai.enable = true;
      choose-launcher = {
        enable = false; # keeping around for documentation
        user = "${cfg.user.name}";
      };
      raycast = {
        enable = false;
        user = "${cfg.user.name}";
      };
    };
    services.container.enable = true;

    system = {
      keyboard = optionalAttrs (cfg.keyboard) {
        enableKeyMapping = true;
        remapCapsLockToControl = true;
      };
      defaults = {
        SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;
        loginwindow = {
          GuestEnabled = false;
          DisableConsoleAccess = true;
        };
        WindowManager = optionalAttrs (cfg.interface) {
          HideDesktop = true;
          StandardHideWidgets = true;
          StandardHideDesktopIcons = true;
        };
        dock = optionalAttrs (cfg.dock) {
          autohide = true;
          orientation = "bottom";
          showhidden = true;
          mineffect = "scale";
          launchanim = false;
          show-process-indicators = true;
          tilesize = 48;
          static-only = true;
          mru-spaces = false; # disable automatic rearrangement of spaces
          show-recents = false; # disable recents
        };
        finder = optionalAttrs (cfg.finder) {
          AppleShowAllExtensions = true; # show all file extensions
          AppleShowAllFiles = true; # show hidden files
          FXEnableExtensionChangeWarning = false;
          CreateDesktop = false; # disable desktop icons
          ShowPathbar = true; # show breadcrumb path bar
          FXPreferredViewStyle = "Nlsv"; # use list view
        };
        trackpad = optionalAttrs (cfg.trackpad) {
          Clicking = true;
          TrackpadThreeFingerDrag = false; # Disable three finger drag
          Dragging = true;
        };

        NSGlobalDomain = {
          AppleInterfaceStyle = "Dark"; # set dark mode
          AppleInterfaceStyleSwitchesAutomatically = false;
          AppleKeyboardUIMode = 3;
          ApplePressAndHoldEnabled = false;
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticDashSubstitutionEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticQuoteSubstitutionEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSNavPanelExpandedStateForSaveMode = true;
          NSNavPanelExpandedStateForSaveMode2 = true;
          _HIHideMenuBar = true;
          NSWindowResizeTime = 0.001;
          NSAutomaticWindowAnimationsEnabled = false;
          NSTableViewDefaultSizeMode = 1; # small icons in finder
          NSDocumentSaveNewDocumentsToCloud = false; # disable saving to iCloud by default
          "com.apple.sound.beep.volume" = 0.000; # mute beep
          AppleICUForce24HourTime = true; # use 24 hour time
        };
        CustomUserPreferences = {
          "NSGlobalDomain" = {
            "AppleSpacesSwitchOnActivate" = 1; # Disabling this breaks Cmd+Tab
          };
          "com.googlecode.iterm2" = {
            "PrefsCustomFolder" = "~/.config/iterm2";
            "LoadPrefsFromCustomFolder" = 1;
          };
          "org.gpgtools.common" = {
            "UseKeychain" = "NO";
            "DisableKeychain" = "yes";
          };
        };
      };
    };

    # Enable firewall
    networking.applicationFirewall = optionalAttrs (cfg.security) {
      enable = true;
      enableStealthMode = true;
      blockAllIncoming = true;
      allowSignedApp = true;
      allowSigned = true;
    };

    system.activationScripts.postActivation.text =
      ''
        /usr/bin/ulimit -n 10240
      ''
      + optionalString (cfg.security) ''
        /usr/sbin/spctl --master-enable # Enable Gatekeeper
      '';
    home-manager.users.${cfg.user.name} = {
      heywoodlh.home = {
        darwin = {
          nord-terminal = true;
          defaults = {
            enable = true;
            screenshotDir = "${cfg.user.homeDir}/Pictures/screenshots/${config.networking.hostName}";
          };
        };

        # Run the Lima Docker VM in the background
        lima = {
          enable = true;
          docker = {
            enable = true;
            context = true;
          };
          nixos = {
            enable = false;
            nixos-rebuild = false;
          };
        };
      };
    };
  };
}
