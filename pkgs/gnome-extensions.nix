{
  pkgs,
  nixpkgs-stable,
  ...
}: let
  stable = import nixpkgs-stable {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };
in
  pkgs.writeShellScriptBin "gnome-ext-install" ''
    declare -a extensions=("caffeine@patapon.info"
                           "gnomebedtime@ionutbortis.gmail.com"
                           "gsconnect@andyholmes.github.io"
                           "just-perfection-desktop@just-perfection"
                           "native-window-placement@gnome-shell-extensions.gcampax.github.com"
                           "hide-cursor@elcste.com"
                           "user-theme@gnome-shell-extensions.gcampax.github.com"
                           "space-bar@luchrioh"
                           "pip-on-top@rafostar.github.com")

    # gext drives the shell over D-Bus, which only exists inside a GNOME session.
    for _ in $(${pkgs.coreutils}/bin/seq 1 60)
    do
      if ${pkgs.systemd}/bin/busctl --user --no-pager list --no-legend 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q '^org.gnome.Shell.Extensions'
      then
        shell_ready=1
        break
      fi
      ${pkgs.coreutils}/bin/sleep 1
    done

    if [ -z "''${shell_ready:-}" ]
    then
      echo "org.gnome.Shell.Extensions is not on the bus; run this from a GNOME session"
      exit 0
    fi

    for extension in "''${extensions[@]}"
    do
      ${stable.gnome-extensions-cli}/bin/gext install "$extension"
      ${stable.gnome-extensions-cli}/bin/gext enable "$extension"
    done
  ''
