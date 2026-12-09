{
  config,
  lib,
  ...
}: let
  hostPkgs = config.virtualisation.host.pkgs;
  darwinHost = hostPkgs.stdenv.hostPlatform.isDarwin;
  audio =
    ["-device" "intel-hda"]
    ++ (
      if darwinHost
      then ["-audiodev" "coreaudio,id=snd0" "-device" "hda-duplex,audiodev=snd0"]
      else ["-device" "hda-duplex"]
    );
in {
  heywoodlh = {
    workstation = true;
    sshd.enable = true;
    defaults = {
      audio = lib.mkDefault true;
      bluetooth = lib.mkDefault false;
      syncthing = lib.mkDefault false;
      tailscale = lib.mkDefault false;
    };
  };

  services.displayManager.autoLogin = {
    enable = true;
    user = config.heywoodlh.defaults.user.name;
  };

  security.sudo.wheelNeedsPassword = false;

  virtualisation = {
    # A self-contained store keeps the guest closure identical across host platforms so it can be cached
    sharedDirectories = lib.mkForce {};
    mountHostNixStore = lib.mkForce false;
    useNixStoreImage = lib.mkForce true;
    writableStore = lib.mkForce true;
    memorySize = 4096;
    cores = 4;
    diskSize = 40 * 1024;
    graphics = true;
    forwardPorts = [
      {
        host.address = "127.0.0.1";
        host.port = 2222;
        guest.port = 22;
      }
    ];
    qemu = {
      package = hostPkgs.qemu;
      options =
        [
          "-vga"
          "none"
          "-device"
          "virtio-gpu-pci,xres=1920,yres=1080"
        ]
        ++ audio;
    };
  };

  boot.kernelModules = [
    "snd_hda_intel"
    "virtio_gpu"
  ];
}
