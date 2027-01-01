{
  config,
  pkgs,
  lib,
  nixpkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.steam-deck;
in {
  options.heywoodlh.nixos.steam-deck = {
    enable = mkOption {
      default = false;
      description = ''
        Enable heywoodlh Steam Deck configuration.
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
  };

  config = mkIf cfg.enable {
    # Overrides for jovian
    nixpkgs.overlays = mkAfter [
      (_final: prev: {
        _1password-gui =
          (import nixpkgs {
            inherit (prev.stdenv.hostPlatform) system;
            config.allowUnfree = true;
          })._1password-gui;

        # jovian's pipewire fork vendors these changes, so the upstream patches must not be applied
        jovianPackages =
          prev.jovianPackages
          // {
            pipewire = prev.jovianPackages.pipewire.overrideAttrs (old: {
              patches =
                builtins.filter
                (p:
                  !(lib.any
                    (name: lib.hasSuffix name (builtins.toString p))
                    ["0060-libjack-path.patch" "libcamera-0.8-compat.patch"]))
                (old.patches or []);
            });
          };
      })
    ];

    heywoodlh = {
      sshd = {
        enable = true;
        tailscale = true;
      };
      nixos = {
        kde = {
          enable = true;
          user = cfg.user;
        };
        gaming = {
          enable = true;
          user = cfg.user;
        };
      };
    };

    environment.systemPackages = with pkgs; [
      moonlight-qt
    ];

    stylix.targets.plymouth.enable = mkForce false;

    # Steam Deck uses KDE, not GNOME — disable Stylix's GNOME target to avoid
    # fetching gnome-shell source unnecessarily
    home-manager.users.${cfg.user} = {...}: {
      stylix.targets.gnome.enable = false;
    };

    # Jovian-NixOS provides its own gamescope; disable the nixpkgs one to avoid conflicts
    programs.gamescope.enable = mkForce false;

    services.displayManager = {
      gdm.enable = mkForce false;
      defaultSession = mkForce "gamescope-wayland";
      sddm = {
        enable = true;
        wayland.enable = true;
      };
    };

    # No need for extra stuff on Deck
    heywoodlh.umbriel.enable = mkForce false;
    heywoodlh.cosmic = mkForce false;
    heywoodlh.nixos.portmaster.enable = lib.mkForce false;

    jovian = {
      steam = {
        enable = true;
        autoStart = true;
        user = cfg.user;
        desktopSession = "plasma";
      };
      devices.steamdeck.enable = true;
    };
  };
}
