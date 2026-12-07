{
  writeShellScriptBin,
  vm,
  ...
}: let
  runVm = "${vm}/bin/${vm.meta.mainProgram}";
in
  writeShellScriptBin "nixos" ''
    set -eu

    state_dir="''${NIXOS_VM_STATE_DIR:-''${XDG_DATA_HOME:-$HOME/.local/share}/nixos-vm}"
    disk="''${NIXOS_VM_DISK:-$state_dir/disk.qcow2}"

    usage() {
      echo "usage: nixos [--reset] [--help] [qemu arguments...]"
      echo
      echo "Boot the desktop NixOS VM from the Nix store with QEMU."
      echo
      echo "  --reset   delete the disk image and boot a fresh system"
      echo "  --help    show this message"
      echo
      echo "Arguments after the flags are passed to QEMU."
      echo
      echo "Environment:"
      echo "  NIXOS_VM_STATE_DIR  state directory (current: $state_dir)"
      echo "  NIXOS_VM_DISK       disk image (current: $disk)"
      echo "  QEMU_OPTS           extra QEMU arguments"
      echo "  QEMU_KERNEL_PARAMS  extra kernel parameters"
      echo
      echo "SSH is forwarded on 127.0.0.1:2222."
    }

    case "''${1:-}" in
      -h | --help)
        usage
        exit 0
        ;;
      --reset)
        shift
        echo "Removing disk image: $disk"
        rm -f "$disk"
        ;;
    esac

    disk_dir="''${disk%/*}"
    mkdir -p "$disk_dir"
    export NIX_DISK_IMAGE="$disk"

    if [ ! -e "$disk" ]; then
      echo "Creating disk image from the Nix store: $disk"
    fi

    exec ${runVm} "$@"
  ''
