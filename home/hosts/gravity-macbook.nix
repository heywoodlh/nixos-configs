{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../linux.nix
    ../desktop.nix
    ../linux/desktop.nix
    ../roles/kiwix.nix
  ];

  home = {
    username = "heywoodlh";
    homeDirectory = "/home/heywoodlh";
    stateVersion = lib.mkForce "26.11";
  };

  heywoodlh.home = {
    onepassword.enable = true;
    # The distro package is the only 1Password on this host; the shim keeps the module's paths pointing at it.
    onepassword.package = pkgs.runCommand "1password-distro" {} ''
      mkdir -p $out/bin $out/share/1password
      ln -s /usr/bin/1password $out/bin/1password
      ln -s /usr/share/1password/1Password-BrowserSupport $out/share/1password/1Password-BrowserSupport
    '';
    spotify-soloist.enable = true;
    gnome = true;
    llm.enable = true;
    niri.enable = true;
    stylix.enable = true;
    noctalia.batteryWidget = true;
    # Zink breaks Noctalia's Wayland objects here, and the Nix wl-mirror lacks an EGL driver, so use software GL and the distro wl-mirror.
    noctalia.runtime = let
      wlMirror = pkgs.runCommand "wl-mirror-distro" {} ''
        mkdir -p $out/bin
        ln -s /usr/bin/wl-mirror $out/bin/wl-mirror
      '';
    in
      pkgs.writeShellScriptBin "noctalia" ''
        PATH=${wlMirror}/bin:$PATH LIBGL_ALWAYS_SOFTWARE=1 exec /usr/bin/noctalia "$@"
      '';
    # The Nix ghostty cannot load an EGL driver here; the distro build provides one.
    ghostty.package = pkgs.writeShellScriptBin "ghostty" ''
      exec /usr/bin/ghostty "$@"
    '';
  };

  # The home-manager unit hard-codes the Nix build, which cannot open Gravity's DRM device.
  xdg.configFile."systemd/user/niri.service.d/10-binary.conf".text = ''
    [Service]
    ExecStart=
    ExecStart=/usr/bin/niri --session
  '';

  home.packages = [
    pkgs.nerd-fonts.jetbrains-mono
  ];
}
