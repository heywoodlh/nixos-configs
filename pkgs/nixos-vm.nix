{
  stdenv,
  writeShellScriptBin,
  qemu,
  e2fsprogs,
  vm,
  ...
}: let
  runVm = "${vm}/bin/${vm.meta.mainProgram}";
  isDarwin = stdenv.hostPlatform.isDarwin;
in
  writeShellScriptBin "nixos" ''
    set -eu

    state_dir="''${NIXOS_VM_STATE_DIR:-''${XDG_DATA_HOME:-$HOME/.local/share}/nixos-vm}"
    disk="''${NIXOS_VM_DISK:-$state_dir/disk.qcow2}"
    memory="''${NIXOS_VM_MEMORY:-}"
    cores="''${NIXOS_VM_CORES:-}"
    disk_size="''${NIXOS_VM_DISK_SIZE:-}"
    full_grab="''${NIXOS_VM_FULL_GRAB:-}"
    swap_opt_cmd="''${NIXOS_VM_SWAP_OPT_CMD:-}"
    darwin_host=${
      if isDarwin
      then "1"
      else "0"
    }

    usage() {
      echo "usage: nixos [--reset] [--memory MB] [--cores N] [--disk-size GB] [--full-grab] [qemu arguments...]"
      echo
      echo "Boot the desktop NixOS VM from the Nix store with QEMU."
      echo
      echo "  --reset          delete the disk image and boot a fresh system"
      echo "  --memory MB      guest RAM in MiB (default: 4096)"
      echo "  --cores N        guest vCPUs (default: 4)"
      echo "  --disk-size GB   size of a newly created disk image (default: 40)"
      echo "  --full-grab      capture every key, including macOS shortcuts (needs Accessibility)"
      echo "  --swap-opt-cmd   swap Option and Command in the guest (macOS only)"
      echo "  --help           show this message"
      echo
      echo "Other arguments are passed to QEMU."
      echo
      echo "Environment:"
      echo "  NIXOS_VM_STATE_DIR     state directory (current: $state_dir)"
      echo "  NIXOS_VM_DISK          disk image (current: $disk)"
      echo "  NIXOS_VM_MEMORY        guest RAM in MiB"
      echo "  NIXOS_VM_CORES         guest vCPUs"
      echo "  NIXOS_VM_DISK_SIZE     size of a new disk image in GiB"
      echo "  NIXOS_VM_FULL_GRAB     set to 1 to capture all keys"
      echo "  NIXOS_VM_SWAP_OPT_CMD  set to 1 to swap Option and Command"
      echo "  QEMU_OPTS              extra QEMU arguments"
      echo "  QEMU_KERNEL_PARAMS     extra kernel parameters"
      echo
      echo "SSH is forwarded on 127.0.0.1:2222."
    }

    reset=""
    qemu_args=()
    while [ "$#" -gt 0 ]; do
      case "$1" in
        -h | --help)
          usage
          exit 0
          ;;
        --reset)
          reset=1
          shift
          ;;
        --memory | --cores | --disk-size)
          if [ "$#" -lt 2 ]; then
            echo "$1 needs a value" >&2
            exit 2
          fi
          case "$1" in
            --memory) memory="$2" ;;
            --cores) cores="$2" ;;
            --disk-size) disk_size="$2" ;;
          esac
          shift 2
          ;;
        --full-grab)
          full_grab=1
          shift
          ;;
        --swap-opt-cmd)
          swap_opt_cmd=1
          shift
          ;;
        *)
          qemu_args+=("$1")
          shift
          ;;
      esac
    done

    if [ -n "$reset" ]; then
      echo "Removing disk image: $disk"
      rm -f "$disk"
    fi

    disk_dir="''${disk%/*}"
    mkdir -p "$disk_dir"

    if [ -n "$disk_size" ] && [ -e "$disk" ]; then
      echo "note: --disk-size only applies to new images, use --reset to recreate $disk" >&2
      disk_size=""
    fi

    if [ -n "$disk_size" ]; then
      echo "Creating $disk_size GiB disk image: $disk"
      tmp_dir="$(mktemp -d)"
      ${qemu}/bin/qemu-img create -q -f raw "$tmp_dir/disk.img" "$disk_size"'G'
      ${e2fsprogs}/bin/mkfs.ext4 -q -L nixos "$tmp_dir/disk.img"
      ${qemu}/bin/qemu-img convert -q -f raw -O qcow2 "$tmp_dir/disk.img" "$disk"
      rm -rf "$tmp_dir"
    fi

    export NIX_DISK_IMAGE="$disk"

    if [ ! -e "$disk" ]; then
      echo "Creating disk image from the Nix store: $disk"
    fi

    extra_args=()
    if [ -n "$memory" ]; then
      extra_args+=(-m "$memory")
    fi
    if [ -n "$cores" ]; then
      extra_args+=(-smp "$cores")
    fi

    if [ -n "$full_grab" ] || [ -n "$swap_opt_cmd" ]; then
      if [ "$darwin_host" = "1" ]; then
        display="cocoa"
        if [ -n "$full_grab" ]; then
          display="$display,full-grab=on"
        fi
        if [ -n "$swap_opt_cmd" ]; then
          display="$display,swap-opt-cmd=on"
        fi
        extra_args+=(-display "$display")
      else
        echo "note: --full-grab and --swap-opt-cmd only apply to the macOS display" >&2
      fi
    fi

    exec ${runVm} "''${extra_args[@]}" "''${qemu_args[@]}"
  ''
