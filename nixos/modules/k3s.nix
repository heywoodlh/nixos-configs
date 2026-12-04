{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.heywoodlh.nixos.k3s;
  cascadeCfg = cfg.cascade;
  yaml = pkgs.formats.yaml {};

  kubeletConf = yaml.generate "kubelet.conf" (lib.recursiveUpdate
    ({
        apiVersion = "kubelet.config.k8s.io/v1beta1";
        kind = "KubeletConfiguration";
      }
      // lib.optionalAttrs (cfg.shutdownGracePeriodByPodPriority != []) {
        shutdownGracePeriodByPodPriority =
          map (p: {
            inherit (p) priority;
            shutdownGracePeriodSeconds = p.seconds;
          })
          cfg.shutdownGracePeriodByPodPriority;
      })
    cfg.kubelet);
  registriesYaml = yaml.generate "registries.yaml" cfg.registries;
  shutdownGraceTotal = lib.foldl' (sum: p: sum + p.seconds) 0 cfg.shutdownGracePeriodByPodPriority;
  resolvConf = pkgs.writeText "k3s-resolv.conf" (lib.concatMapStrings (ns: "nameserver ${ns}\n") config.networking.nameservers);

  cascade = pkgs.writeShellApplication {
    name = "k3s-cascade";
    runtimeInputs = with pkgs; [kubectl jq gawk coreutils];
    text = builtins.readFile ../../kubernetes/cascade.sh;
  };
  cascadeStart = pkgs.writeShellScript "k3s-cascade-start" ''
    ${lib.optionalString cascadeCfg.parkOnBoot "${cascade}/bin/k3s-cascade down || true"}
    exec ${cascade}/bin/k3s-cascade up
  '';
  cascadeStop = pkgs.writeShellScript "k3s-cascade-stop" ''
    if [ ${cascadeCfg.parkOnStop} = shutdown ] && ! ${pkgs.systemd}/bin/systemctl list-jobs --no-legend \
        shutdown.target reboot.target poweroff.target halt.target kexec.target | ${pkgs.gnugrep}/bin/grep -q .; then
      echo "k3s is stopping without a shutdown; containers keep running, nothing to park"
      exit 0
    fi
    exec ${cascade}/bin/k3s-cascade down
  '';

  dependencyType = lib.types.submodule {
    options = {
      namespace = lib.mkOption {
        type = lib.types.str;
        description = "Namespace of the dependency.";
      };
      kind = lib.mkOption {
        type = lib.types.enum ["deployment" "statefulset" "daemonset"];
        default = "deployment";
        description = "Workload kind of the dependency.";
      };
      name = lib.mkOption {
        type = lib.types.str;
        description = "Name of the dependency.";
      };
    };
  };
  shutdownGroupType = lib.types.submodule {
    options = {
      priority = lib.mkOption {
        type = lib.types.int;
        description = "Lowest pod priority in this shutdown group.";
      };
      seconds = lib.mkOption {
        type = lib.types.ints.unsigned;
        description = "Grace period for pods in this group during node shutdown.";
      };
    };
  };
in {
  options.heywoodlh.nixos.k3s = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Run this host as a k3s server.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.k3s;
      description = "k3s package to run.";
    };
    disable = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Packaged k3s components to disable (e.g. traefik).";
    };
    clusterCidr = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Pod network CIDR.";
    };
    serviceCidr = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Service network CIDR.";
    };
    nodeCidrMaskSize = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = "Size of the pod CIDR assigned to each node.";
    };
    nodeIp = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "IP address the node advertises.";
    };
    tlsSans = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Extra hostnames or IPs for the API server certificate.";
    };
    extraFlags = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Additional flags passed to k3s.";
    };
    clusterInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Interface other cluster nodes connect over; it is trusted and gets the k3s cluster ports.";
    };
    kubelet = lib.mkOption {
      inherit (yaml) type;
      default = {};
      description = "KubeletConfiguration settings, merged over the module defaults.";
    };
    registries = lib.mkOption {
      inherit (yaml) type;
      default = {};
      description = "Contents of /etc/rancher/k3s/registries.yaml (mirrors, rewrites, auth); k3s restarts when it changes.";
    };
    shutdownGracePeriodByPodPriority = lib.mkOption {
      type = lib.types.listOf shutdownGroupType;
      default = [];
      description = "Graceful node shutdown groups; logind waits for their total.";
    };
    kubeconfigUser = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "User who gets a copy of the admin kubeconfig at /opt/k3s/config.";
    };
    cleanupFailedAdmission = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Every 5 minutes, delete pods stuck in UnexpectedAdmissionError or Unknown (device plugin races).";
    };
    nofileLimit = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = "Open file limit for every login session.";
    };

    cascade = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Park unprioritized workloads (and any annotated
          heywoodlh.io/cascade=always) at 0 replicas when the host shuts
          down; when k3s starts, wait for dependencies, then restore them one
          at a time, highest PriorityClass first.
        '';
      };
      maxCpu = lib.mkOption {
        type = lib.types.ints.between 0 100;
        default = 70;
        description = "Wait for node CPU at or below this percent before each restore (0 disables).";
      };
      maxMemory = lib.mkOption {
        type = lib.types.ints.between 0 100;
        default = 85;
        description = "Wait for node memory at or below this percent before each restore (0 disables).";
      };
      calmTimeout = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 300;
        description = "Seconds to wait for node metrics and for CPU/memory to calm before moving on anyway.";
      };
      settle = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
        description = "Seconds to pause after starting each restored workload.";
      };
      maxInflight = lib.mkOption {
        type = lib.types.ints.positive;
        default = 4;
        description = "Restored workloads allowed to be rolling out at once (1 restores one at a time).";
      };
      failFast = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 120;
        description = "Give up on a restore once its pods stay in a crash loop or image/config error this many seconds (0 disables).";
      };
      rolloutTimeout = lib.mkOption {
        type = lib.types.str;
        default = "10m";
        description = "Rollout timeout per restored workload.";
      };
      excludeNamespaces = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = ["kube-system" "kube-public" "kube-node-lease"];
        description = "Namespaces whose workloads are never parked.";
      };
      dependencies = lib.mkOption {
        type = lib.types.listOf dependencyType;
        default = [];
        description = "Workloads that must be ready before any parked workload is restored.";
      };
      nodeResources = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Extended resources a node must advertise before any parked workload is restored.";
      };
      drainTimeout = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 240;
        description = "Seconds the stop hook waits for parked pods to exit before k3s stops.";
      };
      dependencyTimeout = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 600;
        description = "Total seconds to wait for dependencies before restoring anyway.";
      };
      parkOnStop = lib.mkOption {
        type = lib.types.enum ["shutdown" "always" "never"];
        default = "shutdown";
        description = ''
          When the stop hook parks workloads: only when the host shuts down or
          reboots (k3s restarts leave containers running), on every k3s stop,
          or never.
        '';
      };
      parkOnBoot = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Also park workloads at boot, so a start after a crash (which skips the stop hook) is cascaded too.";
      };
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      networking.firewall.allowedTCPPorts = [6443];
      networking.firewall.trustedInterfaces = ["cni+"];

      services.k3s = {
        inherit (cfg) package;
        enable = true;
        role = "server";
        clusterInit = false;
        extraFlags = toString (
          map (c: "--disable=${c}") cfg.disable
          ++ ["--kubelet-arg=config=${kubeletConf}"]
          ++ lib.optional (cfg.nodeCidrMaskSize != null) "--kube-controller-manager-arg=node-cidr-mask-size=${toString cfg.nodeCidrMaskSize}"
          ++ lib.optional (cfg.clusterCidr != null) "--cluster-cidr=${cfg.clusterCidr}"
          ++ lib.optional (cfg.serviceCidr != null) "--service-cidr=${cfg.serviceCidr}"
          ++ lib.optional (config.networking.nameservers != []) "--resolv-conf=${resolvConf}"
          ++ map (san: "--tls-san=${san}") cfg.tlsSans
          ++ lib.optional (cfg.nodeIp != null) "--node-ip=${cfg.nodeIp}"
          ++ cfg.extraFlags
        );
      };

      environment.systemPackages = [cfg.package pkgs.nfs-utils];

      systemd.services.k3s.path = with pkgs; [ipset openiscsi];
    }

    (lib.mkIf (cfg.registries != {}) {
      environment.etc."rancher/k3s/registries.yaml".source = registriesYaml;
      systemd.services.k3s.restartTriggers = [registriesYaml];
    })

    (lib.mkIf (cfg.clusterInterface != null) {
      # https://docs.k3s.io/installation/requirements#networking
      networking.firewall.interfaces.${cfg.clusterInterface}.allowedTCPPorts = [6443 2379 2380 8472 10250 51820 51821 5001];
      networking.firewall.trustedInterfaces = [cfg.clusterInterface];
    })

    (lib.mkIf (cfg.shutdownGracePeriodByPodPriority != []) {
      services.logind.settings.Login.InhibitDelayMaxSec = shutdownGraceTotal + 10;
    })

    (lib.mkIf (cfg.kubeconfigUser != null) {
      systemd.services.k3s-kubeconfig = {
        description = "Copy the k3s kubeconfig for ${cfg.kubeconfigUser}";
        wantedBy = ["multi-user.target"];
        after = ["k3s.service"];
        partOf = ["k3s.service"];
        serviceConfig = {
          Type = "oneshot";
          User = "root";
          ExecStart = pkgs.writeShellScript "k3s-setup-config" ''
            ${pkgs.coreutils}/bin/mkdir -p /opt/k3s
            ${pkgs.coreutils}/bin/cp /etc/rancher/k3s/k3s.yaml /opt/k3s/config
            ${pkgs.coreutils}/bin/chown -R ${cfg.kubeconfigUser}: /opt/k3s
          '';
        };
      };

      home-manager.users.${cfg.kubeconfigUser}.home.file = {
        ".kube/config".enable = lib.mkForce false;
        ".config/fish/override.fish".text = ''
          functions -e k9s
          functions -e kubectl
          export KUBECONFIG="/opt/k3s/config"
        '';
      };
    })

    (lib.mkIf cfg.cleanupFailedAdmission {
      systemd.timers.k3s-cleanup-failed-admission = {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "5m";
          OnUnitActiveSec = "5m";
          Unit = "k3s-cleanup-failed-admission.service";
        };
      };

      systemd.services.k3s-cleanup-failed-admission = {
        description = "Delete pods stuck in UnexpectedAdmissionError or Unknown";
        environment.KUBECONFIG = "/etc/rancher/k3s/k3s.yaml";
        path = with pkgs; [gawk gnugrep findutils coreutils kubectl];
        script = ''
          kubectl get pods -A | grep -E 'UnexpectedAdmissionError|ContainerStatusUnknown|Unknown' | while read -r line
          do
            namespace=$(echo "$line" | awk '{print $1}')
            pod=$(echo "$line" | awk '{print $2}')
            kubectl delete -n "$namespace" pod "$pod"
          done
        '';
        serviceConfig = {
          Type = "oneshot";
          User = "root";
        };
      };
    })

    (lib.mkIf (cfg.nofileLimit != null) {
      security.pam.loginLimits = [
        {
          domain = "*";
          type = "-";
          item = "nofile";
          value = toString cfg.nofileLimit;
        }
      ];
    })

    (lib.mkIf cascadeCfg.enable {
      environment.systemPackages = [cascade];

      systemd.services.k3s-cascade = {
        description = "Cascade k3s workloads on start and park them on stop";
        after = ["k3s.service"];
        partOf = ["k3s.service"];
        wantedBy = ["multi-user.target" "k3s.service"];
        restartIfChanged = false;
        environment = {
          KUBECONFIG = "/etc/rancher/k3s/k3s.yaml";
          CASCADE_MAX_CPU = toString cascadeCfg.maxCpu;
          CASCADE_MAX_MEMORY = toString cascadeCfg.maxMemory;
          CASCADE_CALM_TIMEOUT = toString cascadeCfg.calmTimeout;
          CASCADE_METRICS_WAIT = toString cascadeCfg.calmTimeout;
          CASCADE_SETTLE = toString cascadeCfg.settle;
          CASCADE_MAX_INFLIGHT = toString cascadeCfg.maxInflight;
          CASCADE_FAIL_FAST = toString cascadeCfg.failFast;
          CASCADE_TIMEOUT = cascadeCfg.rolloutTimeout;
          CASCADE_EXCLUDE_NAMESPACES = lib.concatStringsSep " " cascadeCfg.excludeNamespaces;
          CASCADE_DEPENDENCIES = lib.concatMapStringsSep " " (d: "${d.namespace}/${d.kind}/${d.name}") cascadeCfg.dependencies;
          CASCADE_NODE_RESOURCES = lib.concatStringsSep " " cascadeCfg.nodeResources;
          CASCADE_DEPENDENCY_TIMEOUT = toString cascadeCfg.dependencyTimeout;
          CASCADE_DRAIN_TIMEOUT = toString cascadeCfg.drainTimeout;
        };
        serviceConfig =
          {
            Type = "simple";
            RemainAfterExit = true;
            ExecStart = "-${cascadeStart}";
            TimeoutStopSec = cascadeCfg.drainTimeout + 120;
          }
          // lib.optionalAttrs (cascadeCfg.parkOnStop != "never") {
            ExecStop = "-${cascadeStop}";
          };
      };
    })
  ]);
}
