{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.nixos.nvidia-hang-watchdog;

  # NVIDIA teardown holds the RM API rwsem; a fault or stuck TLB invalidate
  # there leaves every later caller blocked in rwsem_down_write_slowpath.
  watchdog = pkgs.writeShellScript "nvidia-hang-watchdog.sh" ''
    set -u
    state=/run/nvidia-hang-watchdog.count
    threshold=${toString cfg.rebootAfterChecks}

    stuck=""
    for pid in $(${pkgs.procps}/bin/ps -eo pid=,stat= | ${pkgs.gawk}/bin/awk '$2 ~ /^D/ { print $1 }'); do
      stack=$(cat "/proc/$pid/stack" 2>/dev/null) || continue
      case "$stack" in
        *nvidia*) ;;
        *) continue ;;
      esac
      case "$stack" in
        *rmapiLockAcquire*|*rwsem_down_write_slowpath*|*kgmmuInvalidateTlb*|*nvidia_close*|*rm_cleanup_file_private*)
          stuck="$stuck $pid"
          ;;
      esac
    done

    if [[ -z "$stuck" ]]; then
      rm -f "$state"
      exit 0
    fi

    count=0
    if [[ -r "$state" ]]; then
      count=$(cat "$state")
    fi
    count=$((count + 1))
    echo "$count" > "$state"

    echo "nvidia driver deadlock, stuck pids:$stuck (check $count/$threshold)"
    for pid in $stuck; do
      echo "--- pid $pid ($(cat "/proc/$pid/comm" 2>/dev/null))"
      cat "/proc/$pid/stack" 2>/dev/null
    done

    if [[ "$count" -ge "$threshold" ]]; then
      echo "rebooting: the NVIDIA driver holds the RM API lock and cannot recover"
      ${pkgs.systemd}/bin/systemctl reboot --force --force
    fi
  '';
in {
  options.heywoodlh.nixos.nvidia-hang-watchdog = {
    enable = mkOption {
      default = false;
      description = ''
        Reboot the host after the NVIDIA driver wedges on its RM API lock,
        which otherwise leaves the graphical session in D state until a
        physical power cycle.
      '';
      type = types.bool;
    };
    interval = mkOption {
      default = "1min";
      description = ''
        How often to scan for tasks blocked inside the NVIDIA driver.
      '';
      type = types.str;
    };
    rebootAfterChecks = mkOption {
      default = 5;
      description = ''
        Consecutive scans that must observe a wedged task before rebooting.
      '';
      type = types.int;
    };
    panicOnHungTask = mkOption {
      default = true;
      description = ''
        Panic when a task stays uninterruptible past the hung-task timeout,
        so the host reboots itself even when userland can no longer run.
      '';
      type = types.bool;
    };
    panicOnOops = mkOption {
      default = true;
      description = ''
        Treat a kernel Oops as fatal. An Oops in the NVIDIA driver has left
        the RM API lock held, which no recovery short of a reboot survives.
      '';
      type = types.bool;
    };
    rebootDelay = mkOption {
      default = 10;
      description = ''
        Seconds the kernel waits after a panic before rebooting.
      '';
      type = types.int;
    };
  };

  config = mkIf cfg.enable {
    boot.kernelParams =
      optional cfg.panicOnHungTask "hung_task_panic=1"
      ++ optional cfg.panicOnOops "oops=panic"
      ++ optional (cfg.panicOnHungTask || cfg.panicOnOops) "panic=${toString cfg.rebootDelay}";

    systemd.services.nvidia-hang-watchdog = {
      description = "Detect and reboot out of an NVIDIA driver RM-lock deadlock";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = watchdog;
      };
    };

    systemd.timers.nvidia-hang-watchdog = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "2min";
        OnUnitActiveSec = cfg.interval;
        AccuracySec = "15s";
        Unit = "nvidia-hang-watchdog.service";
      };
    };
  };
}
