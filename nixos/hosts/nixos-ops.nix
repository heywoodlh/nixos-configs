{
  config,
  lib,
  pkgs,
  myPkgs,
  modulesPath,
  ssh-keys,
  ...
}: {
  imports = [(modulesPath + "/installer/scan/not-detected.nix")];

  boot.initrd.availableKernelModules = ["xhci_pci" "ehci_pci" "nvme" "usbhid" "usb_storage" "sd_mod" "sr_mod" "sdhci_pci"];
  boot.initrd.kernelModules = [];
  boot.kernelModules = ["kvm-intel"];
  boot.extraModulePackages = [];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/a39f4f63-cf20-40cf-ac89-146ad2c978a5";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/5810-A4D5";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  swapDevices = [
    {device = "/dev/disk/by-uuid/dff97344-2eba-405b-996a-c073e1913ead";}
    {
      device = "/swap";
      size = 8 * 1024;
    }
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  heywoodlh = {
    cloudflared = true;
    sshd.enable = true;
    intel-mac = true;
    nixos = {
      remote-desktop = {
        enable = true;
        user = "ops";
        uid = 1002;
        address = "100.67.47.0";
        headless.enable = true;
      };
      portmaster.enable = lib.mkForce false;
      scrutiny = {
        enable = true;
        port = 3050;
        ntfy = "ntfy://ntfy.barn-banana.ts.net/monitoring";
      };
    };
  };

  system.activationScripts.rebootPowerFailure.text = ''
    ${pkgs.pciutils}/bin/setpci -s 00:1f.0 0xa4.b=0
  '';

  security.sudo.extraConfig = ''
    heywoodlh  ALL=(ALL:ALL)    NOPASSWD:SETENV: ALL
  '';

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
    8642
    9119
    3773
  ];

  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "opencode-setup-ops" ''
      set -euo pipefail
      if [[ "$(id -un)" != "heywoodlh" ]]
      then
        echo "opencode-setup-ops must run as heywoodlh: that user owns the 1Password session and the sudo rights." >&2
        exit 1
      fi

      op="${myPkgs.op-wrapper}/bin/op-wrapper"
      opencode="${pkgs.opencode}/bin/opencode"
      sudo="${config.security.wrapperDir}/sudo"
      home="/home/ops"
      dir="$home/.config/opencode"

      key() {
        local value
        value="$("$op" "$@")"
        if [[ -z "$(${pkgs.coreutils}/bin/tr -d '[:space:]' <<< "$value")" ]]
        then
          echo "Unable to read a credential from 1Password. Run op-unlock first." >&2
          exit 1
        fi
        ${pkgs.coreutils}/bin/printf '%s' "$value"
      }

      install_secret() {
        "$sudo" -u ops ${pkgs.coreutils}/bin/install -d -m 700 "$dir"
        "$sudo" -u ops ${pkgs.coreutils}/bin/tee "$1" > /dev/null
        "$sudo" -u ops ${pkgs.coreutils}/bin/chmod 600 "$1"
      }

      set_env() {
        "$sudo" -u ops ${pkgs.coreutils}/bin/env HOME="$home" "$opencode" service set env "$1" "$2"
      }

      lumo_key="$(key item get qp43o4locdg7gq64nhl5apqcoe --fields api-key --reveal)"
      ${pkgs.coreutils}/bin/printf '%s\n' "$lumo_key" | install_secret "$dir/lumo-api-key"

      juabsd_ollama_key="$(key item get 3wjpym5n2cfjupshea2jzcw3gq --reveal --fields credential)"
      juabsd_claris_key="$(key item get 3wjpym5n2cfjupshea2jzcw3gq --reveal --fields claris)"
      ${pkgs.coreutils}/bin/printf '%s\n' "$juabsd_ollama_key" | install_secret "$dir/juabsd-ollama-api-key"
      ${pkgs.coreutils}/bin/printf '%s\n' "$juabsd_claris_key" | install_secret "$dir/juabsd-claris-api-key"
      set_env JUABSD_OLLAMA_API_KEY "$juabsd_ollama_key"
      set_env JUABSD_CLARIS_API_KEY "$juabsd_claris_key"

      m1_mac_mini_key="$(key item get pgivixbmqvysz4iuk3f3bv4if4 --vault Private --fields api-key --reveal)"
      ${pkgs.coreutils}/bin/printf '%s\n' "$m1_mac_mini_key" | install_secret "$dir/m1-mac-mini-api-key"
      set_env M1_MAC_MINI_API_KEY "$m1_mac_mini_key"

      if [[ -s /home/heywoodlh/.config/unsloth/api-key ]]
      then
        "$sudo" -u ops ${pkgs.coreutils}/bin/install -d -m 700 "$home/.config/unsloth"
        "$sudo" -u ops ${pkgs.coreutils}/bin/tee "$home/.config/unsloth/api-key" < /home/heywoodlh/.config/unsloth/api-key > /dev/null
        "$sudo" -u ops ${pkgs.coreutils}/bin/chmod 600 "$home/.config/unsloth/api-key"
      fi

      "$sudo" -u ops ${pkgs.coreutils}/bin/env HOME="$home" "$opencode" service restart > /dev/null 2>&1 || true
      echo "Wrote ops OpenCode credentials: $dir/lumo-api-key, $dir/juabsd-ollama-api-key, $dir/juabsd-claris-api-key, $dir/m1-mac-mini-api-key"
    '')
  ];

  users.users.ops = {
    isNormalUser = true;
    uid = 1002;
    description = "Ops user";
    linger = true;
    extraGroups = [
      "adbusers"
      "networkmanager"
      "libvirtd"
    ];
    shell = pkgs.bashInteractive;
    homeMode = "755";
    openssh.authorizedKeys.keyFiles = [ssh-keys.outPath];
  };

  home-manager.users.ops = {
    imports = [
      ../../home/modules/skills-mcp.nix
      ../../home/roles/llm.nix
    ];
    home.stateVersion = "25.05";
    systemd.user.enable = true;
    programs.opencode.enable = true;
    programs.opencode.themes.stylix.theme.background = lib.mkForce {
      dark = "none";
      light = "none";
    };
    heywoodlh.home.skills-mcp = {
      enable = true;
      memosUrl = "http://memos.barn-banana.ts.net";
    };
    home.activation.docker-rootless-context = ''
      if ! ${pkgs.docker-client}/bin/docker context ls | grep -iq rootless
      then
        ${pkgs.docker-client}/bin/docker context create rootless --docker "host=unix:///run/user/$(id -u)/docker.sock" &> /dev/null || true
        ${pkgs.docker-client}/bin/docker context use rootless
      fi
    '';
    heywoodlh.home = {
      hermes = {
        enable = true;
        dashboard = {
          enable = true;
          address = "100.67.47.0";
        };
        remote = {
          enable = true;
          host = "nixos-ops.barn-banana.ts.net";
        };
        model = {
          default = "z-ai/glm-5.3-flash";
          provider = "OpenRouter";
        };
        environmentFiles = [
          "/home/ops/.hermes.env"
          "/home/ops/.config/opentodo/env"
        ];
        extraPlugins = [
          (pkgs.runCommand "claude-subscription-directsdk" {} ''
            cp -r ${pkgs.fetchFromGitHub {
              owner = "NousResearch";
              repo = "hermes-official-plugins";
              rev = "1e326ddd28ae261821d7714d106fe114999a0bba";
              hash = "sha256-9sxRw20aMkbGQXxoa5SEFGDDudwQq3GvGyKL8Yl0I/U=";
            }}/claude-subscription-directsdk $out
          '')
        ];
        settings = {
          dashboard.public_url = "https://hermes.heywoodlh.io";
          mcp_servers.opentodo = {
            url = "http://todo.barn-banana.ts.net/mcp";
            headers.Authorization = "Bearer \${MCP_OPENTODO_API_KEY}";
            connect_timeout = 60;
            enabled = true;
          };
        };
      };
      t3 = {
        enable = true;
        address = "100.67.47.0";
        hermes.enable = true;
        notifications.ntfy = {
          enable = true;
          url = "http://ntfy.barn-banana.ts.net/t3";
          clickTarget = "ios";
        };
      };
    };
    # OpenTodo MCP server: the URL entry serves T3 Code's native agent drivers
    # (Claude, Codex); the ACP Hermes provider gets the same server from
    # heywoodlh.home.hermes.settings above. The token comes from
    # /home/ops/.config/opentodo/env, loaded below so ${MCP_OPENTODO_API_KEY}
    # resolves in settings.json.
    programs.t3code.userSettings.mcpServers.opentodo = {
      url = "http://todo.barn-banana.ts.net/mcp";
      headers.Authorization = "Bearer \${MCP_OPENTODO_API_KEY}";
    };
    systemd.user.services.t3code.Service.EnvironmentFile = ["-/home/ops/.config/opentodo/env"];
  };
}
