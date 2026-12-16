{
  config,
  lib,
  pkgs,
  self,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.ghostty;
  stdenv = pkgs.stdenv;
  system = stdenv.hostPlatform.system;
  myTmux = self.packages.${system}.tmux;
in {
  options = {
    heywoodlh.home.ghostty = {
      enable = mkOption {
        default = false;
        description = ''
          Enable heywoodlh vicinae configuration.
        '';
        type = types.bool;
      };
      command = mkOption {
        default = "${myTmux}/bin/tmux";
        description = ''
          Ghostty default command.
        '';
        type = types.str;
      };
      fontSize = mkOption {
        default =
          if stdenv.hostPlatform.isDarwin
          then 16
          else 14;
        description = ''
          Ghostty font size.
        '';
        type = types.int;
      };
      quickTerminalKeybind = mkOption {
        default = "global:ctrl+grave_accent=toggle_quick_terminal";
        description = ''
          Keybinding for Quick Terminal.
        '';
        type = types.str;
      };
      extraSettings = mkOption {
        default = {};
        description = ''
          Extra settings to append to ghostty home-manager configuration.
        '';
        type = types.attrs;
      };
      package = mkOption {
        default = pkgs.ghostty;
        defaultText = literalExpression "pkgs.ghostty";
        description = ''
          Ghostty package to install; foreign-distro hosts point this at the system build.
        '';
        type = types.package;
      };
    };
  };

  config = mkIf cfg.enable {
    programs.ghostty = {
      enable = true;
      package =
        if stdenv.hostPlatform.isDarwin
        then null
        else cfg.package;
      settings =
        {
          command = cfg.command;
          auto-update = "off";
          font-size = cfg.fontSize;
          bell-features = "no-system,no-audio,attention,title,border";
          background-opacity = 0.95;
          # The session's systemd unit may start in /; keep terminals in the home directory.
          working-directory = config.home.homeDirectory;
        }
        // optionalAttrs (stdenv.hostPlatform.isDarwin) {
          macos-window-shadow = false;
          initial-window = false;
          window-decoration = "auto";
          quick-terminal-space-behavior = "remain";
          quick-terminal-animation-duration = 0.1;
          quick-terminal-autohide = false;
          quick-terminal-position = "center";
          quick-terminal-size = "99%,97%";
          keybind = [
            cfg.quickTerminalKeybind
          ];
        }
        // optionalAttrs (stdenv.hostPlatform.isLinux) {
          window-theme = "ghostty";
          quick-terminal-position = "top";
          quick-terminal-size = "97%";
          quick-terminal-autohide = true;
          # Quick terminal is a wlr-layer-shell surface; overlay keeps it above fullscreen windows too.
          gtk-quick-terminal-layer = "overlay";
        }
        // cfg.extraSettings;
    };
  };
}
