{
  pkgs,
  lib,
  self,
  helium,
  ...
}:
with lib; let
  vscodeSettingsDir =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "Library/Application Support/Code/User"
    else ".config/Code/User";
  code-reset = pkgs.writeShellScriptBin "code-reset" ''
    rm -rf ~/.vscode ~/Documents/Code ${vscodeSettingsDir}
  '';
  notifyCmd =
    if pkgs.stdenv.hostPlatform.isDarwin
    then ''/usr/bin/osascript -e "display notification \"$1\" with title \"NixOS VM\"" >/dev/null 2>&1 || true''
    else ''${pkgs.libnotify}/bin/notify-send "NixOS VM" "$1" >/dev/null 2>&1 || true'';
  nixos-desktop = pkgs.writeShellScriptBin "nixos-desktop" ''
    set -eu

    ref="${self}#nixos"
    nix_bin="${pkgs.nix}/bin/nix"
    notify() {
      ${notifyCmd}
    }

    if ! "$nix_bin" path-info "$ref" >/dev/null 2>&1; then
      log="''${TMPDIR:-/tmp}/nixos-desktop-build.log"
      "$nix_bin" build --accept-flake-config --no-link "$ref" >"$log" 2>&1 &
      pid=$!
      notify "Building NixOS VM in the background with PID $pid"
      echo "Building NixOS VM in the background with PID $pid (log: $log)"
      if ! wait "$pid"; then
        notify "NixOS VM build failed, see $log"
        echo "NixOS VM build failed, see $log" >&2
        exit 1
      fi
    fi

    exec "$nix_bin" \
      --extra-experimental-features "nix-command flakes" \
      run --accept-flake-config "$ref" -- "$@"
  '';
  system = pkgs.stdenv.hostPlatform.system;
in {
  home.packages = with pkgs;
    [
      android-tools
      code-reset
      nixos-desktop
      pkgs.mdp
    ]
    ++ optionals (pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64) [
      helium.packages.${system}.helium
    ];

  # Logbash wrapper
  home.file.".config/fish/config.fish" = {
    enable = true;
    text = ''
      function logbash
        kubectl exec -it -n monitoring $(kubectl get pods -n monitoring | grep -i logbash | head -1 | awk '{print $1}') -- logbash $argv
      end
    '';
  };

  heywoodlh.home = {
    marp.enable = true;
    ghostty.enable = true;
    cava = pkgs.stdenv.hostPlatform.isLinux;
    applications = let
      browser =
        if pkgs.stdenv.hostPlatform.isDarwin
        then "/Applications/Helium.app/Contents/MacOS/Helium"
        else "${pkgs.chromium}/bin/chromium";
    in [
      {
        name = "Hermes";
        command = "${browser} --app=https://voice.heywoodlh.io/?wake=1 --disable-application-cache --media-cache-size=1 --disk-cache-size=1";
      }
    ];
    librewolf = {
      enable = true;
      search = "kagi";
      socks = {
        proxy = "10.64.0.1";
        port = 1080;
      };
    };
  };
}
