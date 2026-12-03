{
  pkgs,
  kubelib,
  nixhelm,
}: let
  base = kubelib.buildHelmChart {
    name = "istio-base";
    chart = (nixhelm.charts {inherit pkgs;}).istio.base;
    namespace = "istio-system";
    values = {};
  };
  control = kubelib.buildHelmChart {
    name = "istiod";
    chart = (nixhelm.charts {inherit pkgs;}).istio.istiod;
    namespace = "istio-system";
    values = {
      resources = {
        requests = {
          cpu = "100m";
          memory = "512Mi";
        };
        limits = {
          cpu = "1";
          memory = "1Gi";
        };
      };
      meshConfig.extensionProviders = [
        {
          name = "crowdsec";
          envoyExtAuthzGrpc = {
            service = "crowdsec-bouncer.security.svc.cluster.local";
            port = 8080;
          };
        }
      ];
    };
  };
  gateway = kubelib.buildHelmChart {
    name = "plex-gateway";
    chart = (nixhelm.charts {inherit pkgs;}).istio.gateway;
    namespace = "istio-system";
    values = {
      replicaCount = 1;
      autoscaling.enabled = false;
      resources = {
        limits = {
          cpu = "500m";
          memory = "256Mi";
        };
        requests = {
          cpu = "10m";
          memory = "64Mi";
        };
      };
      nodeSelector."kubernetes.io/hostname" = "homelab";
      service = {
        type = "LoadBalancer";
        loadBalancerIP = "192.168.1.22";
        externalTrafficPolicy = "Local";
        annotations = {
          "tailscale.com/expose" = "true";
          "tailscale.com/hostname" = "plex";
          "tailscale.com/tags" = "tag:plex";
        };
        ports = [
          {
            name = "status-port";
            port = 15021;
            targetPort = 15021;
            protocol = "TCP";
          }
          {
            name = "plex-https";
            port = 32400;
            targetPort = 32400;
            nodePort = 32400;
            protocol = "TCP";
          }
        ];
      };
    };
  };
  immichGateway = kubelib.buildHelmChart {
    name = "immich-gateway";
    chart = (nixhelm.charts {inherit pkgs;}).istio.gateway;
    namespace = "istio-system";
    values = {
      replicaCount = 1;
      autoscaling.enabled = false;
      resources = {
        limits = {
          cpu = "500m";
          memory = "256Mi";
        };
        requests = {
          cpu = "10m";
          memory = "64Mi";
        };
      };
      nodeSelector."kubernetes.io/hostname" = "homelab";
      service = {
        type = "LoadBalancer";
        loadBalancerIP = "192.168.1.22";
        externalTrafficPolicy = "Local";
        ports = [
          {
            name = "http";
            port = 80;
            targetPort = 80;
            protocol = "TCP";
          }
          {
            name = "https";
            port = 443;
            targetPort = 443;
            protocol = "TCP";
          }
        ];
      };
    };
  };
  immichTailscaleGateway = kubelib.buildHelmChart {
    name = "immich-tailscale-gateway";
    chart = (nixhelm.charts {inherit pkgs;}).istio.gateway;
    namespace = "istio-system";
    values = {
      replicaCount = 1;
      autoscaling.enabled = false;
      resources = {
        limits = {
          cpu = "500m";
          memory = "256Mi";
        };
        requests = {
          cpu = "10m";
          memory = "64Mi";
        };
      };
      nodeSelector."kubernetes.io/hostname" = "homelab";
      service = {
        type = "LoadBalancer";
        loadBalancerClass = "tailscale";
        externalTrafficPolicy = "Local";
        annotations = {
          "tailscale.com/expose" = "true";
          "tailscale.com/hostname" = "immich";
          "tailscale.com/tags" = "tag:http";
        };
        ports = [
          {
            name = "status-port";
            port = 15021;
            targetPort = 15021;
            protocol = "TCP";
          }
          {
            name = "http";
            port = 80;
            targetPort = 80;
            protocol = "TCP";
          }
        ];
      };
    };
  };
in
  pkgs.runCommand "istio" {} ''
    cat ${base} ${control} ${gateway} ${immichGateway} ${immichTailscaleGateway} > $out
  ''
