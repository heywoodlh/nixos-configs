{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.darwin.linux-builder;

  homeDir = config.heywoodlh.defaults.user.homeDir;

  builderMachine = findFirst (machine: machine.hostName == "linux-builder") null config.nix.buildMachines;

  # nix-darwin installs the builder key as root:nixbld 0600, so only root can use it
  syncKeys = pkgs.writeShellScript "linux-builder-keys" ''
    set -eu
    key=/etc/nix/builder_ed25519
    [ -e "$key" ] || exit 0

    entry="linux-builder $(printf '%s' ${escapeShellArg builderMachine.publicHostKey} | ${pkgs.coreutils}/bin/base64 -d)"

    for dir in /var/root/.ssh ${homeDir}/.ssh; do
      ${pkgs.coreutils}/bin/mkdir -p "$dir"
      ${pkgs.coreutils}/bin/install -m 600 "$key" "$dir/builder_ed25519"
      ${pkgs.coreutils}/bin/touch "$dir/known_hosts"
      ${pkgs.gnugrep}/bin/grep -qxF "$entry" "$dir/known_hosts" || printf '%s\n' "$entry" >> "$dir/known_hosts"
      ${pkgs.coreutils}/bin/chmod 600 "$dir/known_hosts"
    done

    ${pkgs.coreutils}/bin/chown ${config.heywoodlh.defaults.user.name} ${homeDir}/.ssh/builder_ed25519 ${homeDir}/.ssh/known_hosts
  '';
in {
  options.heywoodlh.darwin.linux-builder = {
    enable = mkOption {
      default = false;
      description = ''
        Enable the nix-darwin Linux builder VM.
      '';
      type = types.bool;
    };
    memory = mkOption {
      default = 6144;
      description = ''
        RAM in MiB for the builder VM. The nix-darwin default of 3072 is too small for many Linux closures.
      '';
      type = types.ints.positive;
    };
    cores = mkOption {
      default = 2;
      description = ''
        vCPUs for the builder VM and the number of concurrent jobs it accepts.
      '';
      type = types.ints.positive;
    };
    diskSize = mkOption {
      default = 40960;
      description = ''
        Disk size in MiB for the builder VM. Changing it recreates the image.
      '';
      type = types.ints.positive;
    };
    ephemeral = mkOption {
      default = false;
      description = ''
        Wipe the builder's filesystem on every restart instead of keeping its store.
      '';
      type = types.bool;
    };
  };

  config = mkIf cfg.enable {
    nix.linux-builder = {
      enable = true;
      inherit (cfg) ephemeral;
      config = {
        virtualisation = {
          memorySize = mkForce cfg.memory;
          cores = mkForce cfg.cores;
          darwin-builder.diskSize = mkForce cfg.diskSize;
        };
      };
    };

    # The user's nix build needs its own readable copy of the builder key
    environment.etc."ssh/ssh_config.d/101-linux-builder-user.conf".text = ''
      Host linux-builder
        IdentityFile ~/.ssh/builder_ed25519
    '';

    launchd.daemons.linux-builder-keys = {
      script = "exec ${syncKeys}";
      serviceConfig = {
        RunAtLoad = true;
        WatchPaths = ["/etc/nix/builder_ed25519"];
      };
    };
  };
}
