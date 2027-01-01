{
  description = "heywoodlh kubernetes flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-old.url = "github:NixOS/nixpkgs/nixos-24.05"; # For deprecated substituteAll function
    flake-utils.url = "github:numtide/flake-utils";
    crowdsec-helm = {
      url = "github:crowdsecurity/helm-charts/crowdsec-0.24.2";
      flake = false;
    };
    envoy-bouncer-helm = {
      url = "github:kdwils/envoy-proxy-crowdsec-bouncer/v0.8.1";
      flake = false;
    };
    nfs-helm = {
      url = "github:kubernetes-sigs/nfs-subdir-external-provisioner";
      flake = false;
    };
    nix-kube-generators.url = "github:farcaller/nix-kube-generators";
    nixhelm = {
      url = "github:nix-community/nixhelm";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.nix-kube-generators.follows = "nix-kube-generators";
      inputs.poetry2nix.inputs = {
        flake-utils.follows = "nixhelm/flake-utils";
        systems.follows = "nixhelm/flake-utils/systems";
      };
    };
    wazuh = {
      url = "github:wazuh/wazuh-kubernetes/v4.9.0";
      flake = false;
    };
    crossplane = {
      url = "github:upbound/universal-crossplane/release-1.18";
      flake = false;
    };
    elastic-cloud = {
      url = "github:elastic/cloud-on-k8s/v3.0.0";
      flake = false;
    };
    krew2nix = {
      url = "github:eigengrau/krew2nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    kasmweb = {
      url = "github:kasmtech/kasm-helm/release/1.16.0";
      flake = false;
    };
    harbor-helm = {
      url = "github:goharbor/harbor-helm/v1.19.4";
      flake = false;
    };
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-old,
    flake-utils,
    nfs-helm,
    nix-kube-generators,
    nixhelm,
    crowdsec-helm,
    envoy-bouncer-helm,
    wazuh,
    crossplane,
    elastic-cloud,
    krew2nix,
    kasmweb,
    harbor-helm,
  }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      oldpkgs = import nixpkgs-old {
        inherit system;
        config.allowUnfree = true;
      };
      indentLines = n: text: let
        pad = pkgs.lib.concatStrings (builtins.genList (_: " ") n);
      in
        pkgs.lib.concatMapStringsSep "\n" (l:
          if l == ""
          then l
          else pad + l) (pkgs.lib.splitString "\n" (pkgs.lib.removeSuffix "\n" text));
      mkKubeDrv = pkgName: args: let
        yaml = oldpkgs.substituteAll args;
      in
        builtins.derivation {
          name = pkgName;
          inherit system;
          builder = "${pkgs.bash}/bin/bash";
          args = [
            "-c"
            ''
              ${pkgs.coreutils}/bin/cp ${yaml} $out
            ''
          ];
        };
      kubelib = nix-kube-generators.lib {inherit pkgs;};
      ts-env = pkgs.writeShellScriptBin "tsenv" ''
        TS_CLIENT_ID="$(op-wrapper.sh read 'op://Personal/odnjqovwnyxpltktqd3a5yzqpy/password')"
        TS_SECRET="$(op-wrapper.sh read 'op://Personal/qv3mc3sgnpgw6yfuxtgf6xseou/password')"

        echo export TS_CLIENT_ID="$TS_CLIENT_ID"
        echo export TS_SECRET="$TS_SECRET"
      '';
      talos-wrapper = pkgs.writeShellScriptBin "talosctl" ''
        mkdir -p ~/tmp/talos
        item="op://kubernetes/h6d3bdi7yx2kvrk64u2lolva74"

        [[ -e ~/tmp/talos/controlplane.yaml ]] || ${pkgs._1password-cli}/bin/op read "$item/controlplane.yaml" > ~/tmp/talos/controlplane.yaml
        [[ -e ~/tmp/talos/talosconfig ]] || ${pkgs._1password-cli}/bin/op read "$item/talosconfig" > ~/tmp/talos/talosconfig
        [[ -e ~/tmp/talos/worker.yaml ]] || ${pkgs._1password-cli}/bin/op read "$item/worker.yaml" > ~/tmp/talos/worker.yaml
        [[ -e ~/tmp/talos/storage.yaml ]] || ${pkgs._1password-cli}/bin/op read "$item/storage.yaml" > ~/tmp/talos/storage.yaml

        ${pkgs.talosctl}/bin/talosctl --talosconfig ~/tmp/talos/talosconfig $@
      '';
      onepassworditem = pkgs.writers.writePython3Bin "onepassitem.py" {libraries = [pkgs.python3Packages.PyGithub];} ''
        import argparse

        parser = argparse.ArgumentParser(description="Create a OnePasswordItem")
        parser.add_argument("--name", help="Name of secret", required=True)
        parser.add_argument("--namespace", help="Namespace", required=True)
        parser.add_argument("--itemPath", help="Path of item", required=True)

        args = parser.parse_args()

        item = """
        ---
        apiVersion: onepassword.com/v1
        kind: OnePasswordItem
        metadata:
          name: "{0}"
          namespace: "{1}"
        spec:
          itemPath: "{2}"
        """

        print(item.format(args.name, args.namespace, args.itemPath))
      '';
    in {
      packages = {
        "cert-manager" = kubelib.buildHelmChart {
          name = "cert-manager";
          chart = (nixhelm.charts {inherit pkgs;}).jetstack.cert-manager;
          namespace = "cert-manager";
          values = {
            crds.enabled = true;
            prometheus.enabled = false;
          };
        };
        crowdsec = let
          core = kubelib.buildHelmChart {
            name = "crowdsec";
            chart = "${crowdsec-helm}/charts/crowdsec";
            namespace = "security";
            values = {
              container_runtime = "containerd";
              agent.enabled = false;
              appsec.enabled = false;
              tls.enabled = false;
              lapi = {
                resources = {
                  limits = {
                    cpu = "200m";
                    memory = "256Mi";
                  };
                  requests = {
                    cpu = "10m";
                    memory = "64Mi";
                  };
                };
                env = [
                  {
                    name = "BOUNCER_KEY_istio";
                    valueFrom.secretKeyRef = {
                      name = "crowdsec-bouncer-key";
                      key = "password";
                    };
                  }
                ];
              };
            };
          };
          bouncerCredentials = pkgs.writeText "crowdsec-bouncer-credentials.yaml" ''
            apiVersion: onepassword.com/v1
            kind: OnePasswordItem
            metadata:
              name: crowdsec-bouncer-key
              namespace: security
            spec:
              itemPath: "vaults/kubernetes/items/f2lulift3dcnyqxcqqrsq65fku"
            ---
          '';
          bouncer = kubelib.buildHelmChart {
            name = "crowdsec-bouncer";
            chart = "${envoy-bouncer-helm}/charts/envoy-proxy-bouncer";
            namespace = "security";
            values = {
              nameOverride = "crowdsec-bouncer";
              image.tag = "v0.8.1";
              resources = {
                limits = {
                  cpu = "200m";
                  memory = "256Mi";
                };
                requests = {
                  cpu = "10m";
                  memory = "64Mi";
                };
              };
              config.bouncer = {
                lapiURL = "http://crowdsec-service.security.svc.cluster.local:8080";
                apiKeySecretRef = {
                  name = "crowdsec-bouncer-key";
                  key = "password";
                };
                tls.enabled = false;
              };
            };
          };
        in
          pkgs.runCommand "crowdsec" {nativeBuildInputs = [pkgs.yq-go];} ''
            cat ${bouncerCredentials} ${core} ${bouncer} | yq eval 'select(.kind != null) | .metadata.namespace = "security"' - > $out
          '';
        "1password-connect" = kubelib.buildHelmChart {
          name = "1password-connect";
          chart = (nixhelm.charts {inherit pkgs;})."1password".connect;
          namespace = "kube-system";
          values = {
            # ClusterIP only: the operator reaches it in-cluster, so no node port is published.
            service.type = "ClusterIP";
            # Secrets op-credentials and onepassword-token live only in the cluster, never in this render.
            # Recover credentials: kubectl -n kube-system get secret op-credentials -o jsonpath='{.data.1password-credentials\.json}' | base64 -d | base64 -d > 1password-credentials.json
            # Recover token: kubectl -n kube-system get secret onepassword-token -o jsonpath='{.data.token}' | base64 -d > token.txt
            # New cluster: kubectl -n kube-system create secret generic op-credentials --from-literal=1password-credentials.json="$(base64 -w0 1password-credentials.json)"
            # New cluster: kubectl -n kube-system create secret generic onepassword-token --from-file=token=token.txt
            connect.priorityClassName = "system-cluster-critical";
            operator = {
              create = true;
              priorityClassName = "system-cluster-critical";
              # Automatically restart the operator if secrets are updated
              autoRestart = true;
            };
          };
        };
        "1password-item" = onepassworditem;
        # Intentionally wrong derivation for testing errors, i.e. `nix build .#invalid`
        invalid = pkgs.runCommand "invalid" {} "exit 1";
        android = mkKubeDrv "android" {
          src = ./templates/android.yaml;
          namespace = "machine-learning";
          image = "docker.io/budtmo/docker-android:emulator_14.0_v3.5.2-p0";
          replicas = 1;
          hostfolder = "/media/data-ssd/android";
          nodename = "homelab";
        };
        arma-reforger = mkKubeDrv "arma-reforger" {
          src = ./templates/arma-reforger.yaml;
          namespace = "gaming";
          replicas = 1;
          hostfolder = "/media/data-ssd/games/arma-reforger";
          nodename = "homelab";
          address = "100.77.128.95";
        };
        attic = mkKubeDrv "attic" {
          src = ./templates/attic.yaml;
          namespace = "default";
          replicas = 1;
          image = "docker.io/heywoodlh/attic:47752427561f1c34debb16728a210d378f0ece36";
          hostfolder = "/media/data-ssd/attic";
          nix_image = "docker.io/heywoodlh/nix:2.35.4";
          builder_hostfolder = "/media/data-ssd/nix-builder";
        };
        actual = mkKubeDrv "actual" {
          src = ./templates/actual.yaml;
          namespace = "default";
          replicas = 1;
          image = "docker.io/actualbudget/actual-server:25.12.0-alpine";
          hostfolder = "/media/data-ssd/actual";
        };
        # After applying this, run the following: `kubectl apply -f ./kubectl/argo-nix-configmap.yaml`
        argo = kubelib.buildHelmChart {
          name = "argo";
          chart = (nixhelm.charts {inherit pkgs;}).argoproj.argo-cd;
          namespace = "argo";
          values = {
            repoServer = {
              volumes = [
                {
                  name = "nix-cmp-config";
                  configMap = {name = "nix-cmp-config";};
                }
                {
                  name = "nix-cmp-tmp";
                  emptyDir = {};
                }
                {
                  name = "nix-cmp-nix";
                  emptyDir = {};
                }
                {
                  name = "nix-cmp-home";
                  emptyDir = {};
                }
              ];
              initContainers = [
                {
                  name = "nix-bootstrap";
                  command = ["sh" "-c" "cp -a /nix/* /nixvol && chown -R 999 /nixvol/*"];
                  image = "docker.io/nixos/nix:latest";
                  imagePullPolicy = "Always";
                  volumeMounts = [
                    {
                      mountPath = "/nixvol";
                      name = "nix-cmp-nix";
                    }
                  ];
                }
              ];
              extraContainers = [
                {
                  name = "nix-cmp-plugin";
                  command = ["/var/run/argocd/argocd-cmp-server"];
                  image = "docker.io/nixos/nix:latest";
                  imagePullPolicy = "Never";
                  securityContext = {
                    runAsNonRoot = true;
                    runAsUser = 999;
                  };
                  volumeMounts = [
                    {
                      mountPath = "/var/run/argocd";
                      name = "var-files";
                    }
                    {
                      mountPath = "/home/argocd/cmp-server/plugins";
                      name = "plugins";
                    }
                    {
                      mountPath = "/home/argocd/cmp-server/config/plugin.yaml";
                      subPath = "plugin.yaml";
                      name = "nix-cmp-config";
                    }
                    {
                      mountPath = "/etc/passwd";
                      subPath = "passwd";
                      name = "nix-cmp-config";
                    }
                    {
                      mountPath = "/etc/nix/nix.conf";
                      subPath = "nix.conf";
                      name = "nix-cmp-config";
                    }
                    {
                      mountPath = "/tmp";
                      name = "nix-cmp-tmp";
                    }
                    {
                      mountPath = "/nix";
                      name = "nix-cmp-nix";
                    }
                    {
                      mountPath = "/home/nix";
                      name = "nix-cmp-home";
                    }
                  ];
                }
              ];
            };
          };
        };
        atuin = mkKubeDrv "atuin" {
          src = ./templates/atuin.yaml;
          namespace = "default";
          replicas = 1;
          image = "ghcr.io/atuinsh/atuin:18.30.1";
          postgres_image = "docker.io/postgres:14";
        };
        beeper-bridges = mkKubeDrv "beeper-bridges" {
          src = ./templates/beeper-bridges.yaml;
          namespace = "messaging";
          replicas = 1;
          image = "ghcr.io/beeper/bridge-manager:8ff78f238554b359e24eb196649eaea0179a700b";
          hostfolder = "/media/data-ssd/beeper";
        };
        # Run the following before deploying:
        # nix run .#1password-item -- --name dev-password --namespace default --itemPath "vaults/kubernetes/items/boofeqmvt6vmcdqsyzczhiwqre" | kubectl apply -f -
        dev = mkKubeDrv "dev" {
          src = ./templates/dev.yaml;
          namespace = "default";
          replicas = 1;
          image = "docker.io/heywoodlh/dev:2026_12_snapshot";
        };
        cleanup = mkKubeDrv "cleanup" {
          src = ./templates/cleanup.yaml;
          namespace = "cleanup";
          image = "docker.io/alpine/k8s:1.34.1@sha256:ec714df3813b5405292860f8a1c55c5727bf8c33c88992f1e981efad8065547f";
        };
        cloudflared = mkKubeDrv "cloudflared" {
          src = ./templates/cloudflared.yaml;
          namespace = "cloudflared";
          image = "docker.io/cloudflare/cloudflared:2026.12.2";
          replicas = 2;
        };
        cloudtube = mkKubeDrv "cloudtube" {
          src = ./templates/cloudtube.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/cloudtube:2024_12";
          second_image = "docker.io/heywoodlh/second:2023_12";
          replicas = 1;
        };
        coder = mkKubeDrv "coder" {
          src = ./templates/coder.yaml;
          namespace = "coder";
          version = "2.8.3";
          image = "ghcr.io/coder/coder:v2.40.4";
          access_url = "https://coder.heywoodlh.io";
          replicas = "1";
          port = "80";
          postgres_version = "16.1.0";
          postgres_image = "docker.io/bitnami/postgresql:16.6.0";
          postgres_replicas = "1";
          postgres_storage_class = "local-path";
        };
        comfyui = mkKubeDrv "comfyui" {
          src = ./templates/comfyui.yaml;
          namespace = "default";
          image = "ghcr.io/lecode-official/comfyui-docker:latest";
          hostfolder = "/media/data-ssd/comfyui";
        };
        coredns = mkKubeDrv "coredns" {
          src = ./templates/coredns.yaml;
          namespace = "coredns";
          image = "docker.io/coredns/coredns:1.15.0";
          replicas = "1";
        };
        coredns-kube-system = mkKubeDrv "coredns-kube-system" {
          src = ./templates/kube-system-coredns.yaml;
        };
        "crossplane" = kubelib.buildHelmChart {
          name = "crossplane";
          chart = "${crossplane}/cluster/charts/universal-crossplane";
          namespace = "upbound-system";
          values = {};
        };
        davmail = mkKubeDrv "davmail" {
          src = ./templates/davmail.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/davmail:7.2.0";
          hostfolder = "/media/data-ssd/davmail";
          nodename = "homelab";
        };
        drawio = mkKubeDrv "drawio" {
          src = ./templates/draw-io.yaml;
          namespace = "drawio";
          tag = "23.0.0";
          port = "80";
          replicas = "1";
        };
        duplicati = mkKubeDrv "duplicati" {
          src = ./templates/duplicati.yaml;
          namespace = "default";
          image = "docker.io/linuxserver/duplicati:2.4.1";
          hostfolder = "/media/data-ssd/duplicati";
          nodename = "homelab";
        };
        elastic-cloud-operator = kubelib.buildHelmChart {
          name = "elastic-cloud-operator";
          chart = "${elastic-cloud}/deploy/eck-operator";
          namespace = "monitoring";
          values.image.tag = "3.0.0";
        };
        elastic-cloud-elastic-stack = mkKubeDrv "elastic-stack" {
          src = ./templates/elastic-stack.yaml;
          namespace = "monitoring";
          version = "8.17.5";
          elasticsearch_nodecount = 1;
          kibana_nodecount = 1;
          logstash_nodecount = 1;
          hostfolder = "/media/data-ssd/elastic";
          nodename = "homelab";
        };
        ersatztv = mkKubeDrv "ersatztv" {
          src = ./templates/ersatztv.yaml;
          namespace = "media";
          image = "ghcr.io/ersatztv/ersatztv:latest";
          replicas = 1;
          hostfolder = "/media/data-ssd/ersatztv";
          hostmediafolder = "/media/home-media";
          nodename = "homelab";
        };
        flan-scan = mkKubeDrv "flan-scan" {
          src = ./templates/flan-scan.yaml;
          namespace = "monitoring";
          image = "docker.io/heywoodlh/flan-scan:2025_12";
          http_image = "docker.io/heywoodlh/http-files:v2.11.9";
          hostfolder = "/media/data-ssd/flan-scan";
          replicas = 1;
        };
        fleetdm = mkKubeDrv "fleetdm" {
          src = ./templates/fleetdm.yaml;
          namespace = "monitoring";
          image = "docker.io/fleetdm/fleet:v4.96.1";
          ntfy_webhook_image = "docker.io/heywoodlh/fleetdm-ntfy-webhook@sha256:2e985cf861e8b287428d285b100391c353f21ad41e97fc2f0f3f2bcf66276c41";
          mysql_image = "docker.io/mysql:8.4.13";
          redis_image = "docker.io/redis:8.0-M02-alpine3.21";
          replicas = 1;
          logs_hostfolder = "/media/data-ssd/syslog/fleet";
        };
        foldingathome = mkKubeDrv "foldingathome" {
          src = ./templates/foldingathome.yaml;
          namespace = "foldingathome";
          image = "lscr.io/linuxserver/foldingathome:8.5.6";
          hostfolder = "/media/data-ssd/foldingathome";
          replicas = 1;
        };
        fuse-device-plugin = mkKubeDrv "fuse-device-plugin" {
          src = ./templates/fuse-device-plugin.yaml;
        };
        gomuks = mkKubeDrv "gomuks" {
          src = ./templates/gomuks.yaml;
          namespace = "default";
          image = "dock.mau.dev/tulir/gomuks:latest";
          replicas = 1;
        };
        grafana = mkKubeDrv "grafana" {
          src = ./templates/grafana.yaml;
          namespace = "monitoring";
          image = "docker.io/grafana/grafana:11.6.16";
          storageclass = "local-path";
        };
        grayjay = mkKubeDrv "grayjay" {
          src = ./templates/grayjay.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/grayjay:2026_12";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/grayjay";
        };
        hashtopolis = mkKubeDrv "hashtopolis" {
          src = ./templates/hashtopolis.yaml;
          namespace = "security";
          frontend_image = "docker.io/hashtopolis/frontend:latest";
          backend_image = "docker.io/hashtopolis/backend:latest";
          agent_image = "docker.io/hashtopolis/agent:master";
          mysql_image = "docker.io/mysql:8.4";
          hostfolder = "/media/data-ssd/hashtopolis";
          nodename = "homelab";
        };
        healthchecks = mkKubeDrv "healthchecks" {
          src = ./templates/healthchecks.yaml;
          namespace = "monitoring";
          image = "docker.io/curlimages/curl:8.24.0";
        };
        heralding = mkKubeDrv "heralding" {
          src = ./templates/heralding.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/heralding:1.0.7";
          replicas = 1;
        };
        hermes-agent = mkKubeDrv "hermes-agent" {
          src = ./templates/hermes-agent.yaml;
          namespace = "machine-learning";
          image = "docker.io/heywoodlh/hermes-agent:2026.9.24";
          replicas = 1;
          hostfolder = "/media/data-ssd/hermes-agent";
          syncthing = "/media/data_pool/syncthing";
          nodename = "homelab";
        };
        home-assistant = mkKubeDrv "home-assistant" {
          src = ./templates/home-assistant.yaml;
          namespace = "default";
          timezone = "America/Denver";
          image = "ghcr.io/home-assistant/home-assistant:2026.12.4";
          matter_image = "ghcr.io/home-assistant-libs/python-matter-server:8.1";
          frigate_image = "ghcr.io/blakeblackshear/frigate:stable";
          eufy_image = "docker.io/bropat/eufy-security-ws:latest";
          port = 80;
          replicas = 1;
          nodename = "homelab";
          hostfolder = "/media/data-ssd/home-assistant";
        };
        homebridge = mkKubeDrv "homebridge" {
          src = ./templates/homebridge.yaml;
          namespace = "default";
          image = "docker.io/homebridge/homebridge:latest";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/homebridge";
        };
        homepage = mkKubeDrv "homepage" {
          src = ./templates/homepage.yaml;
          image = "ghcr.io/gethomepage/homepage:v1.13.2";
          namespace = "default";
        };
        http-files = mkKubeDrv "http-files" {
          src = ./templates/http-files.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/http-files:v2.11.9";
          curl_image = "docker.io/curlimages/curl:8.24.0";
          replicas = 1;
          nodename = "homelab";
          kiwixfolder = "/media/services_pool/kiwix";
          kiwix_schedule = "0 3 * * 0";
          zim_urls = indentLines 4 (builtins.readFile ./kiwix/zims.txt);
          zim_download_script = indentLines 4 (builtins.readFile ./kiwix/download.sh);
          apk_schedule = "30 2 * * 0";
          apk_sources = indentLines 4 (builtins.readFile ./kiwix/apks.txt);
          apk_download_script = indentLines 4 (builtins.readFile ./kiwix/download-apks.sh);
        };
        immich = mkKubeDrv "immich" rec {
          src = ./templates/immich.yaml;
          namespace = "default";
          version = "v3.2.2";
          timezone = "America/Denver";
          image = "ghcr.io/immich-app/immich-server:${version}";
          postgres_image = "ghcr.io/immich-app/postgres:14-vectorchord0.4.3-pgvectors0.2.0@sha256:bcf63357191b76a916ae5eb93464d65c07511da41e3bf7a8416db519b40b1c23";
          valkey_image = "docker.io/valkey/valkey:8@sha256:81db6d39e1bba3b3ff32bd3a1b19a6d69690f94a3954ec131277b9a26b95b3aa";
          replicas = 1;
          hostfolder = "/media/data-ssd/immich";
          datafolder = "/media/data_pool/immich/data";
        };
        immich-machine-learning = mkKubeDrv "immich-machine-learning" rec {
          src = ./templates/immich-ml.yaml;
          namespace = "default";
          version = "v3.2.2";
          timezone = "America/Denver";
          image = "ghcr.io/immich-app/immich-machine-learning:${version}-openvino";
          replicas = 1;
          hostfolder = "/media/data-ssd/immich-ml";
        };
        intel-device-plugin = mkKubeDrv "intel-device-plugin" {
          src = ./templates/intel-device-plugin.yaml;
          namespace = "default";
          version = "v0.35.0";
          replicas = 1;
        };
        intel-gpu-plugin = mkKubeDrv "intel-gpu-plugin" rec {
          src = ./templates/intel-gpu-plugin.yaml;
          version = "0.35.0";
          image = "docker.io/intel/intel-gpu-plugin:${version}";
        };
        iperf = mkKubeDrv "iperf" {
          src = ./templates/iperf3.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/iperf3:3.16-r0";
          replicas = 1;
        };
        juabsd-forwarder = mkKubeDrv "juabsd-forwarder" {
          src = ./templates/juabsd-forwarder.yaml;
          namespace = "default";
          image = "docker.io/tailscale/tailscale:v1.106.6";
          forwarder_image = "docker.io/library/caddy:2.11.9";
          forwards_checksum = builtins.hashFile "sha256" ./templates/juabsd-forwarder.yaml;
          replicas = 1;
        };
        jellyfin = mkKubeDrv "jellyfin" {
          src = ./templates/jellyfin.yaml;
          namespace = "default";
          tag = "20231213.1-unstable";
          replicas = 1;
        };
        # Create ns first: kubectl create ns kasmweb
        "kasmweb" = kubelib.buildHelmChart {
          name = "kasmweb";
          chart = "${kasmweb}/kasm-single-zone";
          namespace = "kasmweb";
          values = {
            global = {
              namespace = "kasmweb";
              hostname = "kasmweb";
              altHostnames = [
                "kasm-proxy.kasmweb.svc.cluster.local"
                "kasmweb.heywoodlh.io"
              ];
            };
          };
        };
        istio = import ./istio.nix {inherit pkgs kubelib nixhelm;};
        harbor = import ./harbor.nix {inherit pkgs kubelib harbor-helm;};
        kubevirt = mkKubeDrv "kubevirt" {
          src = ./templates/kubevirt.yaml;
          version = "v1.4.0";
        };
        kodus = mkKubeDrv "kodus" {
          src = ./templates/kodus.yaml;
          namespace = "kodus";
          image_tag = "2.2.13";
          postgres_image = "docker.io/pgvector/pgvector:pg16";
          mongodb_image = "docker.io/mongo:8.3.18";
          rabbitmq_image = "ghcr.io/kodustech/kodus-rabbitmq:4.2.2-kodus.1";
          replicas = 1;
          hostfolder = "/media/data-ssd/kodus";
          nodename = "homelab";
          web_hostname = "kodus";
          api_hostname = "kodus-api";
          web_url = "https://kodus.heywoodlh.io";
          # juabsd-ollama's inkling model, reached through the in-cluster forwarder that sets his required Host header.
          llm_model = "inkling-2-mini:26b-a5b-nvfp4";
          llm_base_url = "http://juabsd-forwarder.default.svc.cluster.local:8017/gptoss/v1";
          config_checksum = builtins.hashFile "sha256" ./templates/kodus.yaml;
        };
        # For whatever reason, Tailscale's 'tailscale.com/tailnet-ip' doesn't seem to work
        # Manually set the IPs in the Tailscale admin UI
        lancache = mkKubeDrv "lancache" {
          src = ./templates/lancache.yaml;
          namespace = "default";
          dns_image = "docker.io/heywoodlh/lancache-dns@sha256:80d62e475b4de8a373950104c766ab727dbca3fbf7d308d875c83ecb9ada7f83";
          # kube-dns resolves tailnet names; NextDNS (profile 93c264) is the public fallback
          dns_upstream = "10.43.0.10; 45.90.30.89; 45.90.28.89";
          dns_ip = "100.80.187.50";
          cache_ip = "100.64.156.9";
          cache_disk_size = "1000g";
          cache_index_size = "500m";
          cache_max_age = "3650d";
          cache_hostDir = "/media/services_pool/lancache";
          cache_image = "docker.io/lancachenet/monolithic@sha256:3253f1b5d2fe84d5a423a8cb8edab0d44a131bd1057248106415e3fd3d0ca542";
          cache_generic = "true";
          timezone = "America/Denver";
          replicas = 1;
          nodename = "homelab";
        };
        limit-ranges = mkKubeDrv "limit-ranges" {
          src = ./templates/limit-ranges.yaml;
        };
        lmstudio = mkKubeDrv "lmstudio" {
          src = ./templates/lmstudio.yaml;
          namespace = "machine-learning";
          # 2026-09-25-ls34; resolved from Docker Hub for reproducible deploys.
          image = "docker.io/linuxserver/lm-studio@sha256:3183a63d7ef121426a9f8dd908f095626aaa7f6fcf4e941d232c02bfbf4c58d7";
          hostfolder = "/media/data-ssd/lmstudio";
          model = "google/gemma-4-e4b";
          model_context_length = 32768;
        };
        llama = mkKubeDrv "llama" {
          src = ./templates/llama.yaml;
          namespace = "default";
          image = "ghcr.io/mostlygeek/llama-swap:vulkan";
          hostfolder = "/media/data-ssd/llama";
        };
        longhorn = mkKubeDrv "longhorn" {
          src = ./templates/longhorn.yaml;
          namespace = "longhorn-system";
          version = "1.5.5";
        };
        media = mkKubeDrv "media" {
          src = ./templates/media.yaml;
          namespace = "media";
          replicas = 1;
          media_uid = "995";
          plex_image = "docker.io/linuxserver/plex:1.43.5.11079-b3b13e506-ls333";
          plex_hostfolder = "/media/config/services/plex";
          git_image = "docker.io/alpine/git:v2.54.1@sha256:27279f417b0d0f6267fe22468fb12ecc2dd84783e6b44a6642d1c31f61e174b7";
          certbot_image = "docker.io/certbot/dns-cloudflare:v5.10.0@sha256:6d5e1e84f687ce81786c97cbeccb9dda94d86bbb29a81dbb85527bd68008d77d";
          radarr_image = "docker.io/linuxserver/radarr:6.3.0.10514-ls315";
          radarr_hostfolder = "/media/config/services/radarr";
          sonarr_image = "docker.io/linuxserver/sonarr:4.0.19.2979-ls323";
          sonarr_hostfolder = "/media/config/services/sonarr";
          lidarr_image = "ghcr.io/hotio/lidarr:release-3.1.0.4875";
          lidarr_hostfolder = "/media/config/services/lidarr";
          readarr_image = "docker.io/linuxserver/readarr:nightly-version-0.4.19.2811";
          readarr_hostfolder = "/media/config/services/readarr";
          sabnzbd_image = "docker.io/linuxserver/sabnzbd:5.2.1-unstable";
          sabnzbd_hostfolder = "/media/config/services/sabnzbd";
          tautulli_image = "docker.io/tautulli/tautulli:v2.19.2";
          tautulli_hostfolder = "/media/config/services/tautulli/config";
          qbittorrent_image = "docker.io/linuxserver/qbittorrent:5.2.3_v2.0.14-ls475";
          qbittorrent_hostfolder = "/media/config/services/qbittorrent";
          libation_image = "docker.io/rmcrackan/libation:14.6.0-rc.3";
          libation_hostfolder = "/media/config/services/libation";
          seerr_image = "ghcr.io/seerr-team/seerr:v3.5.2";
          seerr_hostfolder = "/media/config/services/seerr";
          tdarr_server_image = "ghcr.io/haveagitgat/tdarr:3.14.00";
          tdarr_node_image = "ghcr.io/haveagitgat/tdarr_node:3.14.00";
          tdarr_hostfolder = "/media/config/services/tdarr";
          tdarr_temp_hostfolder = "/media/data-ssd/tdarr-temp";
          media_hostfolder = "/media/home-media";
          nodename = "homelab";
        };
        metasploit = mkKubeDrv "metasploit" {
          src = ./templates/metasploit.yaml;
          namespace = "machine-learning";
          image = "docker.io/heywoodlh/metasploit:msfrpcd-6.4.132";
          postgres_image = "docker.io/postgres:14";
          replicas = 1;
          hostfolder = "/media/data-ssd/metasploit/msfrpcd";
        };
        meshtastic = mkKubeDrv "meshtastic" {
          src = ./templates/meshtastic.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/contact:8fd48c5e5fa60043d443ecf038df4e28167bec13";
          usb = "/dev/ttyUSB1";
        };
        metrics-server = mkKubeDrv "metrics-server" {
          src = ./templates/metrics-server.yaml;
          image = "registry.k8s.io/metrics-server/metrics-server:v0.9.2";
        };
        metube = mkKubeDrv "metube" {
          src = ./templates/metube.yaml;
          namespace = "default";
          image = "ghcr.io/alexta69/metube:2024-12-04";
          replicas = 1;
        };
        minecraft-bedrock = mkKubeDrv "minecraft-bedrock" {
          src = ./templates/minecraft-bedrock.yaml;
          namespace = "gaming";
          image = "ghcr.io/dmedina559/bedrock-server-manager:stable";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/minecraft";
        };
        minecraft-java = mkKubeDrv "minecraft-bedrock" {
          src = ./templates/minecraft-java.yaml;
          namespace = "gaming";
          image = "docker.io/itzg/minecraft-server:latest";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/minecraft-java";
        };
        memos = mkKubeDrv "memos" {
          src = ./templates/memos.yaml;
          namespace = "memos";
          image = "docker.io/neosmemo/memos:26.11.3@sha256:544d36b5f2a0747addb16e320bd601fddf626e29d71ddcbd371c3443c2636274";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/memos";
          replicas = 1;
        };
        miniflux = mkKubeDrv "miniflux" {
          src = ./templates/miniflux.yaml;
          namespace = "default";
          image = "docker.io/miniflux/miniflux:2.3.7";
          postgres_image = "docker.io/postgres:15.20";
          postgres_replicas = 1;
          nodename = "homelab";
          hostfolder = "/opt/miniflux";
          replicas = 1;
        };
        modsync = mkKubeDrv "modsync" {
          src = ./templates/modsync.yaml;
          namespace = "default";
          image = "docker.io/library/python:3.15.3-alpine3.25";
          rclone_image = "docker.io/rclone/rclone:1.76.1";
          replicas = 1;
          nodename = "homelab";
          hostfolder = "/media/services_pool/mods";
          mods_host = "mods.barn-banana.ts.net";
          sftp_user = "mods";
          sftp_port = "2022";
          http_port = "8080";
          tailscale_hostname = "mods";
          keys_url = "https://github.com/heywoodlh.keys";
          server_py = indentLines 4 (builtins.readFile ./modsync/server.py);
        };
        motioneye = mkKubeDrv "motioneye" {
          src = ./templates/motioneye.yaml;
          namespace = "default";
          storageclass = "local-path";
          tag = "dev-amd64";
          replicas = 1;
          port = 80;
          nodename = "homelab";
        };
        namespaces = mkKubeDrv "namespaces" {
          src = ./templates/namespaces.yaml;
        };
        nfcapd = mkKubeDrv "nfcapd" {
          src = ./templates/nfcapd.yaml;
          namespace = "monitoring";
          image = "docker.io/heywoodlh/nfdump:1.7.8";
          hostfolder = "/media/data-ssd/flows";
        };
        nfs-kube = kubelib.buildHelmChart {
          name = "nfs-kube";
          chart = "${nfs-helm}/charts/nfs-subdir-external-provisioner";
          namespace = "default";
          values = {
            image.tag = "v4.0.2";
            nfs = {
              server = "100.107.238.93";
              path = "/media/virtual-machines/kube";
            };
            storageClass = {
              provisionerName = "nfs-kube";
              name = "nfs-kube";
              reclaimPolicy = "Retain";
            };
            podAnnotations = {
              "tailscale.com/tags" = "tag:nfs-client";
              "tailscale.com/expose" = "true";
            };
            nodeSelector = {
              "env" = "home";
            };
          };
        };
        nomad = let
          nomadImages = {
            kiwix = "ghcr.io/kiwix/kiwix-serve:3.8.2";
            silverbullet = "ghcr.io/silverbulletmd/silverbullet:2.12.1";
            meshtastic_web = "ghcr.io/meshtastic/web:2.7.2";
            caddy = "docker.io/library/caddy:2.11.9-alpine";
            registry = "docker.io/library/registry:2.8.3";
            python = "docker.io/library/python:3.15.2-alpine";
            curl = "docker.io/curlimages/curl:8.23.0";
            skopeo = "quay.io/skopeo/stable:v1.22.3";
            ubuntu = "docker.io/library/ubuntu:24.04";
            alpine = "docker.io/library/alpine:3.24.4";
            archlinux = "docker.io/library/archlinux:base-20261108.0.623074";
          };
          nomadFile = name: builtins.readFile ./nomad/${name};
          nomadConfig = files: pkgs.lib.concatStringsSep "\n" (pkgs.lib.mapAttrsToList (name: text: "  ${name}: |\n${indentLines 4 text}") files);
          dashboardFiles = {
            "index.html" = nomadFile "dashboard.html";
            "docker.html" = nomadFile "docker.html";
          };
          scriptFiles = {
            "appimages.txt" = nomadFile "appimages.txt";
            "comaps-sync.py" = nomadFile "comaps-sync.py";
            "dashboard.Caddyfile" = nomadFile "dashboard.Caddyfile";
            "files-init.sh" = nomadFile "files-init.sh";
            "files.Caddyfile" = nomadFile "files.Caddyfile";
            "images.txt" = nomadFile "images.txt" + pkgs.lib.concatMapStrings (image: "${image}\n") (builtins.attrValues nomadImages);
            "kiwix-serve.sh" = nomadFile "kiwix-serve.sh";
            "lib.sh" = nomadFile "lib.sh";
            "maps-index.html" = nomadFile "maps-index.html";
            "maps-init.sh" = nomadFile "maps-init.sh";
            "maps-server.py" = nomadFile "maps-server.py";
            "meshtastic-web.sh" = nomadFile "meshtastic-web.sh";
            "mirror-apk.sh" = nomadFile "mirror-apk.sh";
            "mirror-debs.sh" = nomadFile "mirror-debs.sh";
            "mirror-pacman.sh" = nomadFile "mirror-pacman.sh";
            "sync-images.sh" = nomadFile "sync-images.sh";
          };
        in
          mkKubeDrv "nomad" {
            src = ./templates/nomad.yaml;
            namespace = "nomad";
            nodename = "homelab";
            hostfolder = "/media/services_pool/nomad/containers";
            kiwixfolder = "/media/services_pool/kiwix";
            kiwix_image = nomadImages.kiwix;
            silverbullet_image = nomadImages.silverbullet;
            meshtastic_web_image = nomadImages.meshtastic_web;
            caddy_image = nomadImages.caddy;
            registry_image = nomadImages.registry;
            python_image = nomadImages.python;
            curl_image = nomadImages.curl;
            skopeo_image = nomadImages.skopeo;
            ubuntu_image = nomadImages.ubuntu;
            alpine_image = nomadImages.alpine;
            archlinux_image = nomadImages.archlinux;
            pmtiles_version = "1.31.2";
            pmtiles_js_version = "4.5.0";
            maplibre_version = "5.24.0";
            basemaps_version = "5.7.2";
            nixos_channel = "nixos-26.05";
            image_sync_schedule = "0 4 * * 0";
            debs_schedule = "0 2 * * 6";
            apk_schedule = "0 4 * * 6";
            pacman_schedule = "30 4 * * 6";
            config_hash = builtins.hashString "sha256" (nomadConfig dashboardFiles + nomadConfig scriptFiles);
            dashboard_config = nomadConfig dashboardFiles;
            script_config = nomadConfig scriptFiles;
          };
        ntfy = mkKubeDrv "ntfy" {
          src = ./templates/ntfy.yaml;
          namespace = "default";
          image = "docker.io/binwiederhier/ntfy:v2.41.0";
          base_url = "http://ntfy.barn-banana.ts.net";
          timezone = "America/Denver";
          replicas = 1;
        };
        nuclei = mkKubeDrv "nuclei" {
          src = ./templates/nuclei.yaml;
          namespace = "nuclei";
          image = "docker.io/heywoodlh/nuclei:v3.11.1";
          interactsh_image = "docker.io/projectdiscovery/interactsh-server:v1.4.1";
          httpd_image = "docker.io/httpd:2.4.72";
          replicas = 1;
        };
        llama-swap = mkKubeDrv "llama-swap" {
          src = ./templates/llama-swap.yaml;
          namespace = "machine-learning";
          image = "ghcr.io/mostlygeek/llama-swap:vulkan";
          litellm_image = "ghcr.io/berriai/litellm:v1.83.3.rc.1";
          litellm_db_image = "postgres:16";
          hostfolder = "/media/data-ssd/llama-swap";
        };
        ollama = mkKubeDrv "ollama" {
          src = ./templates/ollama.yaml;
          namespace = "default";
          # TODO switch back to whyvl/ollama-vulkan when issue 26 is fixed
          #image = "docker.io/mthreads/ollama:0.11.5-rc2-23-g52fe8ce-vulkan-amd64";
          image = "docker.io/ollama/ollama:0.40.26";
          hostfolder = "/media/data-ssd/ollama";
        };
        open-webui = mkKubeDrv "open-webui" {
          src = ./templates/open-webui.yaml;
          namespace = "open-webui";
          webui_image = "ghcr.io/open-webui/open-webui:v0.14.3";
          hostfolder = "/media/data-ssd/open-webui";
        };
        opentodo = mkKubeDrv "opentodo" {
          src = ./templates/opentodo.yaml;
          namespace = "default";
          image = "ghcr.io/opentodoapp/opentodo:1.25.2@sha256:b8d5ffae627264ea9026a5b36f270a077a8961bc1f2463847653e6533a7156aa";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/opentodo";
          replicas = 1;
        };
        palworld = mkKubeDrv "palworld" {
          src = ./templates/palworld.yaml;
          namespace = "palworld";
          image = "docker.io/thijsvanloef/palworld-server-docker:dev";
          hostfolder = "/opt/palworld";
        };
        pinchflat = mkKubeDrv "pinchflat" {
          src = ./templates/pinchflat.yaml;
          namespace = "media";
          image = "keglin/pinchflat:latest";
          replicas = 1;
          hostfolder = "/media/data-ssd/pinchflat";
          hostmediafolder = "/media/home-media/disk3/youtube";
          nodename = "homelab";
        };
        priority-classes = mkKubeDrv "priority-classes" {
          src = ./templates/priority-classes.yaml;
        };
        # Ensure to deploy prometheus-blackbox-exporter first
        prometheus = kubelib.buildHelmChart {
          name = "prometheus";
          chart = (nixhelm.charts {inherit pkgs;}).prometheus-community.prometheus;
          namespace = "monitoring";
          values = {
            server = {
              image = {
                repository = "quay.io/prometheus/prometheus";
                tag = "v3.17.0";
              };
              extraFlags = [
                "storage.tsdb.wal-compression"
              ];
              resources = {
                limits = {
                  cpu = "2";
                  memory = "8192Mi";
                };
                requests = {
                  cpu = "500m";
                  memory = "1024Mi";
                };
              };
            };
            alertmanager.enabled = false;
            kube-state-metrics.enabled = false;
            prometheus-node-exporter.enabled = false;
            prometheus-pushgateway.enabled = false;
            extraScrapeConfigs = ''
              - job_name: "metrics-server"
                scrape_interval: 5m
                static_configs:
                - targets:
                  - metrics-server.kube-system.svc:443
                tls_config:
                  insecure_skip_verify: true

              - job_name: "node"
                scrape_interval: 5m
                static_configs:
                - targets:
                  - homelab.barn-banana.ts.net:9100
                  - spencer-router.barn-banana.ts.net:9100
                  - yasmin-router.barn-banana.ts.net:9100
                  - arlene-router.barn-banana.ts.net:9100
            '';
          };
        };
        prometheus-blackbox-exporter = kubelib.buildHelmChart {
          name = "prometheus";
          chart = (nixhelm.charts {inherit pkgs;}).prometheus-community.prometheus-blackbox-exporter;
          namespace = "monitoring";
          values = {
            image = {
              registry = "quay.io";
              repository = "prometheus/blackbox-exporter";
              tag = "v0.25.0";
            };
          };
        };
        protonmail-bridge = mkKubeDrv "protonmail-bridge" {
          src = ./templates/protonmail-bridge.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/tmp:protonmail-bridge-fix-798e66e";
          ferroxide_image = "docker.io/heywoodlh/ferroxide:2026_12";
          nodename = "homelab";
          hostfolder = "/opt/protonmail-bridge";
          replicas = 1;
        };
        redlib = mkKubeDrv "redlib" {
          src = ./templates/redlib.yaml;
          namespace = "default";
          port = 80;
          replicas = 1;
          image = "quay.io/redlib/redlib:latest";
        };
        redm = mkKubeDrv "redm" {
          src = ./templates/redm.yaml;
          namespace = "gaming";
          replicas = 1;
          image = "docker.io/routmoute/fxserver:28108";
          mysql_image = "docker.io/mariadb:10.11.20";
          hostfolder = "/media/data-ssd/redm";
          nodename = "homelab";
        };
        regexr = mkKubeDrv "regexr" {
          src = ./templates/regexr.yaml;
          namespace = "regexr";
          image = "docker.io/heywoodlh/regexr:1e38271";
          replicas = 1;
        };
        retroarcher = mkKubeDrv "retroarcher" {
          src = ./templates/retroarcher.yaml;
          namespace = "default";
          image = "docker.io/lizardbyte/retroarcher:v2024.922.10155";
          nodename = "homelab";
          hostfolder = "/opt/retroarcher";
          replicas = 1;
        };
        rocketchat = mkKubeDrv "rocketchat" {
          src = ./templates/rocketchat.yaml;
          namespace = "family";
          image = "docker.io/rocketchat/rocket.chat:9.1.3";
          mongodb_image = "docker.io/mongo:8.3";
          nodename = "homelab";
          hostfolder = "/media/services_pool/rocketchat";
          replicas = 1;
        };
        rsshub = mkKubeDrv "rsshub" {
          src = ./templates/rsshub.yaml;
          namespace = "default";
          replicas = 1;
          image = "docker.io/diygod/rsshub:2025-02-19";
          browserless_image = "docker.io/browserless/chrome:1.61-puppeteer-13.1.3";
          browserless_replicas = 1;
          redis_image = "docker.io/redis:7.4.12";
          redis_replicas = 1;
          nodename = "homelab";
          hostfolder = "/opt/rsshub";
        };
        rustdesk = mkKubeDrv "rustdesk" {
          src = ./templates/rustdesk.yaml;
          namespace = "default";
          image = "docker.io/rustdesk/rustdesk-server:1.1.10-3";
          nodename = "homelab";
          hostfolder = "/opt/rustdesk";
          replicas = 1;
        };
        rustdesk-web = mkKubeDrv "rustdesk-web" {
          src = ./templates/rustdesk-web.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/rustdesk-web:1.5.5";
          replicas = 1;
        };
        scrutiny-proxy = mkKubeDrv "scrutiny-proxy" {
          src = ./templates/scrutiny-proxy.yaml;
          namespace = "monitoring";
          image = "docker.io/caddy:2.11-alpine";
          replicas = 1;
        };
        samplicator = mkKubeDrv "samplicator" {
          src = ./templates/samplicator.yaml;
          namespace = "monitoring";
          image = "docker.io/heywoodlh/samplicator:ceeb1d2-2025_04";
          kubectl_image = "docker.io/heywoodlh/kubectl:v1.38.0";
          replicas = 1;
        };
        silverbullet = mkKubeDrv "silverbullet" {
          src = ./templates/silverbullet.yaml;
          namespace = "docs";
          nodename = "homelab";
          image = "ghcr.io/silverbulletmd/silverbullet:v2";
          replicas = 1;
        };
        skyrim-together = mkKubeDrv "skyrim-together" {
          src = ./templates/skyrim-together.yaml;
          namespace = "gaming";
          replicas = 1;
          image = "docker.io/tiltedphoques/st-reborn-server:1.8.4";
          hostfolder = "/media/data-ssd/st-server";
        };
        sons-of-the-forest = mkKubeDrv "sons-of-the-forest" {
          src = ./templates/sons-of-the-forest.yaml;
          namespace = "theforest";
          image = "docker.io/jammsen/sons-of-the-forest-dedicated-server:latest";
          hostfolder = "/media/data-ssd/theforest";
        };
        spindle = mkKubeDrv "spindle" {
          src = ./templates/spindle.yaml;
          namespace = "ci";
          image = "docker.io/heywoodlh/spindle:50574018";
          hostfolder = "/media/data-ssd/spindle";
          nodename = "homelab";
        };
        squid = mkKubeDrv "squid" {
          src = ./templates/squid.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/squid:6.14";
          nodename = "homelab";
          hostfolder = "/opt/squid";
          replicas = 1;
        };
        syncthing = mkKubeDrv "syncthing" {
          src = ./templates/syncthing.yaml;
          namespace = "syncthing";
          nodename = "homelab";
          hostfolder = "/media/data_pool/syncthing";
          image = "docker.io/syncthing/syncthing:1.30.0";
          replicas = 1;
        };
        syslog = mkKubeDrv "syslog" {
          src = ./templates/syslog.yaml;
          namespace = "monitoring";
          hostfolder = "/media/data-ssd/syslog";
          image = "docker.io/linuxserver/syslog-ng:4.11.0";
          logbash_image = "docker.io/heywoodlh/logbash:e1d594e";
          lnav_image = "docker.io/heywoodlh/lnav:35c17f9";
          replicas = 1;
        };
        # Update nixhelm input for updates
        # Setup secret with this command:
        # nix run .#1password-item -- --name operator-oauth --namespace tailscale --itemPath "vaults/kubernetes/items/bwmt642lsbd5drsjcrxxnljkku" | kubectl apply -f -
        "tailscale-operator" = kubelib.buildHelmChart {
          name = "tailscale-operator";
          chart = (nixhelm.charts {inherit pkgs;})."tailscale".tailscale-operator;
          namespace = "tailscale";
          values = {
            operator.priorityClassName = "tailscale";
            operator.resources = {
              requests = {
                cpu = "50m";
                memory = "128Mi";
              };
              limits = {
                cpu = "500m";
                memory = "512Mi";
              };
            };
          };
        };
        tailscale-mullvad-socks-router = mkKubeDrv "tailscale-mullvad-socks-router" {
          src = ./templates/mullvad-socks-router.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/tailscale-mullvad-router:1.104.7";
          replicas = 1;
          hostfolder = "/opt/tailscale-mullvad-router";
          nodename = "homelab";
        };
        tailscale-dns-bridge = mkKubeDrv "tailscale-dns-bridge" {
          src = ./templates/tailscale-dns-bridge.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/tailscale-dns-bridge:1.104.7";
          replicas = 1;
          hostfolder = "/opt/tailscale-dns-bridge";
          nodename = "homelab";
        };
        tor-socks-proxy = mkKubeDrv "tor-socks-proxy" {
          src = ./templates/tor-socks-proxy.yaml;
          namespace = "default";
          image = "docker.io/heywoodlh/tor-socks-proxy:0.4.9.18";
          replicas = 1;
        };
        uptime = mkKubeDrv "uptime" {
          src = ./templates/uptime.yaml;
          namespace = "monitoring";
          replicas = 1;
          image = "docker.io/heywoodlh/bash-uptime:0.0.4";
          ntfy_url = "http://ntfy.default/uptime-notifications";
        };
        valheim = mkKubeDrv "valheim" {
          src = ./templates/valheim.yaml;
          namespace = "gaming";
          image = "docker.io/lloesche/valheim-server:latest";
          nodename = "homelab";
          hostfolder = "/media/data-ssd/valheim";
        };
        # Copy certs first: `scp -r homelab:/opt/wazuh/certs /tmp/certs`
        # Then build with: `nix build .#wazuh --impure`
        wazuh = let
          certs = /tmp/certs;
          finalWazuh = pkgs.stdenv.mkDerivation {
            name = "wazuh-with-certs";
            dontUnpack = true;
            buildPhase = ''
              mkdir -p ./kustomize/wazuh/wazuh-src/wazuh/certs
              cp -rn ${certs}/* ./kustomize/wazuh/wazuh-src/wazuh/certs/
              mkdir -p ./kustomize/wazuh
              cp -rn ${self}/kustomize/wazuh/* ./kustomize/wazuh
              cp -rn ${wazuh}/* ./kustomize/wazuh/wazuh-src
              mkdir -p $out
              cp -r * $out
            '';
          };
        in
          pkgs.stdenv.mkDerivation {
            name = "wazuh";
            dontUnpack = true;
            buildInputs = with pkgs; [
              git
            ];
            buildPhase = ''
              ${pkgs.kubectl}/bin/kubectl kustomize ${finalWazuh}/kustomize/wazuh > $out
            '';
          };
        whishper = mkKubeDrv "whishper" {
          src = ./templates/whishper.yaml;
          namespace = "default";
          replicas = 1;
          image = "docker.io/pluja/whishper:v3.1.4-gpu";
        };
        xpipe = mkKubeDrv "xpipe" {
          src = ./templates/xpipe.yaml;
          namespace = "admin";
          image = "docker.io/heywoodlh/xpipe:latest";
          hostfolder = "/media/data-ssd/xpipe";
          nodename = "homelab";
        };
        yattee-web = mkKubeDrv "yattee-web" {
          src = ./templates/yattee-web.yaml;
          namespace = "media";
          image = "ghcr.io/heywoodlh/yattee-web:0.2.0";
          hostfolder = "/media/data-ssd/yattee-web";
          nodename = "homelab";
        };
        yattee = mkKubeDrv "yattee" {
          src = ./templates/yattee.yaml;
          namespace = "default";
          image = "docker.io/yattee/yattee-server:1.0.12";
          hostfolder = "/media/data-ssd/yattee";
          nodename = "homelab";
        };
        "gods-eye-view" = mkKubeDrv "gods-eye-view" {
          src = ./templates/gods-eye-view.yaml;
          namespace = "default";
          image = "docker.io/node:24.14.0-bookworm@sha256:5a593d74b632d1c6f816457477b6819760e13624455d587eef0fa418c8d0777b";
          hostfolder = "/media/data-ssd/gods-eye";
          source_rev = "9beadbda6333b83f79aa03047e2d851830f01f6b";
        };
        # Kubectl wrapper with plugins
        kubectl = let
          kubectl = krew2nix.packages.${system}.kubectl.withKrewPlugins (plugins: [
            plugins.krew
          ]);
        in
          pkgs.writeShellScriptBin "kubectl" ''
            PATH="$HOME/.krew/bin:$PATH" ${kubectl}/bin/kubectl "$@";
          '';
      };
      devShell = pkgs.mkShell {
        name = "kubernetes-shell";
        buildInputs = with pkgs; [
          argocd
          gitleaks
          k9s
          kubectl
          kubernetes-helm
          kubevirt
          talos-wrapper
          ts-env
        ];
      };
      formatter = pkgs.alejandra;
    });
}
