{
  config,
  pkgs,
  myPkgs,
  ...
}: let
  homeDir = config.home.homeDirectory;
  myTmux = myPkgs.tmux;
  testing = pkgs.writeShellScript "test" ''
    set -eu
    verb="$1"
    if [[ "$verb" == "on" ]]
    then
      action="stop"
      tailscale_verb="down"
    else
      action="start"
      tailscale_verb="up"
    fi
    # nix-darwin bootstraps user agents into the gui domain; legacy load/unload guess the wrong one
    domain="gui/$(/usr/bin/id -u)"
    for label in org.nixos.skhd org.nixos.yabai org.nixos.sketchybar
    do
      plist="$HOME/Library/LaunchAgents/$label.plist"
      if [[ "$action" == "stop" ]]
      then
        /bin/launchctl bootout "$domain/$label" 2>/dev/null || true
      elif [[ -f "$plist" ]]
      then
        /bin/launchctl enable "$domain/$label" 2>/dev/null || true
        /bin/launchctl bootout "$domain/$label" 2>/dev/null || true
        tries=0
        until /bin/launchctl bootstrap "$domain" "$plist" 2>/dev/null
        do
          tries=$((tries + 1))
          if [[ "$tries" -ge 3 ]]
          then
            echo "Failed to load $label" >&2
            exit 1
          fi
          sleep 1
        done
      else
        echo "Skipping $label: $plist not found" >&2
      fi
    done
    /usr/bin/sudo ${pkgs.tailscale}/bin/tailscale $tailscale_verb
  '';
  testing-on = pkgs.writeShellScriptBin "testing-enable" "${testing} on";
  testing-off = pkgs.writeShellScriptBin "testing-disable" "${testing} off";
in {
  imports = [
    ./base.nix
    ./desktop.nix
  ];

  home.packages = with pkgs; [
    fleetctl
    m-cli
    mas
    pinentry_mac
    testing-on
    testing-off
  ];

  home.shellAliases = {
    ls = "ls --color";
  };

  heywoodlh.home = {
    spotify-soloist.enable = true;
    darwin.protondrive = true;
  };

  home.file."Pictures/wallpaper.png" = {
    enable = true;
    source = ../assets/nord-apple.png;
  };

  home.file.".zshenv".text = ''
    test -f /opt/homebrew/bin/brew && eval "$(/opt/homebrew/bin/brew shellenv)"
  '';

  home.file.".config/iterm2/iterm2-profiles.json" = {
    text = import ./iterm/iterm2-profiles.nix {inherit myTmux;};
  };
  home.file.".config/iterm2/com.googlecode.iterm2.plist" = {
    text = import ./iterm/com.googlecode.iterm2.plist.nix {inherit myTmux;};
  };
  home.file.".config/iterm2/README.md" = {
    source = ./iterm/README.md;
  };

  # 1Password config
  programs.git = {
    signing = {
      format = "ssh";
      key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCYn+7oSNHXN3qqDDidw42Vv7fDS0iEpYqaa0wCXRPBlfWAnD81f6dxj/QPGfZtxpl9jvk7nAKpE7RVUvQiJzUC2VM3Bw/4ucT+xliEHo3oesMQQa1AT70VPTbP5PdU7oUpgQWLq39j9XHno2YPJ/WWtuOl/UTjY6IDokkAmNmvft/jqqkiwSkGMmw68qrLFEM7+rNwJV5cXKvvpB6Gqc7qnbJmk1TZ1MRGW5eLjP9ofDqiyoLbnTm7Dw3iHn40GgTcnv5CWGpa0vrKnnLEGrgRB7kR/pyvfsjapkHz0PDvuinQov+MgJfV8B8PHdPC94dsS0DEWJplxhYojtsYa1VZy5zTEMNWICz1QG1yKHN1JQtpbEreHG6DVYvqwnKvK/XN5yiEeiamhD2oKnSh36PexIR0h0AAPO29Ln+anqpRlqJ0nET2CNS04e0vpV4VDJrG6BnyGUQ6CCo7THSq97F4Ne0nY9fpYu5WTFTCh1tTm+nSey0fP/xk22oINl/41VTI/Vk5pNQuuhHUvQupJHw9cD74aKzRddwvgfuAQjPlEuxxsqgFTltTiPF6lZQNeoMIc1OMCRsnl1xNqIepnb7Q5O1CGq+BqtOWh3G4/SPQI5ZUIkOAZegsnPpGWYMrRd7s6LJn5LrBYaY6IvRxmpGOig3tjOUy3fqk7coyTeJXmQ==";
      signByDefault = true;
      signer = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
    };
  };

  home.activation = {
    aerc-link = ''
      mkdir -p ${homeDir}/.config/aerc
      ln -s ${homeDir}/.config/aerc ${homeDir}/Library/Preferences/aerc &>/dev/null || true
    '';
  };

  home.file.".config/fish/config.fish".text = ''
    # Fix for "too many files open" error on MacOS
    builtin ulimit -n 10240

    if test -n "$SSH_CONNECTION"
      set -gx SSH_AUTH_SOCK $HOME/.ssh/agent.sock
      set -gx GIT_CONFIG_COUNT 1
      set -gx GIT_CONFIG_KEY_0 gpg.ssh.program
      set -gx GIT_CONFIG_VALUE_0 ssh-keygen
    end
  '';
}
