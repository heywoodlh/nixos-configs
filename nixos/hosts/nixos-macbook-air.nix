{lib, ...}: {
  imports = [/etc/nixos/hardware-configuration.nix];

  networking.useDHCP = lib.mkDefault true;
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

  boot.loader.systemd-boot.configurationLimit = 3;
  boot.kernelParams = ["hid_apple.swap_fn_leftctrl=1"];
  services.openssh.openFirewall = false;

  heywoodlh = {
    sshd = {
      enable = true;
      tailscale = true;
    };
    apple-silicon = {
      enable = true;
      gravity.enable = true;
    };
  };

  home-manager.users.heywoodlh = {
    wayland.windowManager.niri.extraConfig = ''
      output "eDP-1" {
        scale 2
      }
    '';
    home.sessionVariables = {
      GDK_SCALE = "2";
      XCURSOR_SIZE = "24";
    };
  };
}
