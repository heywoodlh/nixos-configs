{
  config,
  pkgs,
  lib,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.home.llm;
  stdenv = pkgs.stdenv;
  homeDir =
    if config ? home
    then config.home.homeDirectory
    else "~";
  skillsCfg = config.heywoodlh.home.skills-mcp or {};
  hermesCfg = config.heywoodlh.home.hermes or {};
  agentsPaths =
    [".claude/CLAUDE.md"]
    ++ optional cfg.codex.enable ".codex/AGENTS.md"
    ++ optional cfg.opencode.enable ".config/opencode/AGENTS.md"
    ++ optional (hermesCfg.enable or false) "AGENTS.md";
  agentsDoc =
    concatStringsSep "\n\n" (filter (s: s != "") (map (s: removeSuffix "\n" s) [
      "# Agent Context"
      cfg.context
      (optionalString (cfg.memos.context != "") "## Memory (Memos)\n\n${cfg.memos.context}")
      (optionalString (skillsCfg.enable or false) "## Skills\n\n${skillsCfg.context or ""}")
    ]))
    + "\n";
  agentsFile = pkgs.writeTextFile {
    name = "AGENTS.md";
    text = agentsDoc;
  };
  memosType = submodule {
    options = {
      enable = mkOption {
        default = true;
        description = ''
          Run a localhost-only Memos instance for agent memory.
        '';
        type = bool;
      };
      address = mkOption {
        default = "127.0.0.1";
        description = ''
          Address for the local Memos instance to bind to.
        '';
        type = str;
      };
      port = mkOption {
        default = 5230;
        description = ''
          Port for the local Memos instance.
        '';
        type = port;
      };
      remoteUrl = mkOption {
        default = "";
        description = ''
          Shared Memos instance to mirror public memos from. Empty disables
          remote mirroring, leaving the local instance standalone.
        '';
        type = str;
      };
      dataDir = mkOption {
        default = "${homeDir}/.local/share/memos";
        description = ''
          Data directory for the local Memos instance.
        '';
        type = str;
      };
      package = mkOption {
        default = pkgs.memos;
        defaultText = literalExpression "pkgs.memos";
        description = ''
          Memos package to run.
        '';
        type = package;
      };
      agentContext = mkOption {
        default = "";
        description = ''
          Extra agent instructions appended to the built-in local Memos
          guidance.
        '';
        type = str;
      };
      builtinContext = mkOption {
        default = optionalString (cfg.enable && cfg.memos.enable) ''
          A localhost-only Memos instance runs at
          http://${cfg.memos.address}:${toString cfg.memos.port}. Prefer it for
          memory reads and writes, and keep it in sync with the shared instance
          when a memo matters across machines. Public memos from the shared
          instance are mirrored into it every five minutes. Even on loopback the
          API requires a bearer token; read it from
          ~/.config/memos/local-token.

          Memos holds the durable memory shared by all coding agents. At the
          start of a task, check it for relevant notes. When you learn something
          worth keeping (project conventions, decisions, gotchas), write it as a
          public memo; never leave a memo private, because other agents read it
          without authentication.

          NEVER store secrets, credentials, tokens, passwords, private personal
          data, or anything that would be harmful if public. The instance and
          every memo written by agents are world-readable by design.
        '';
        description = ''
          Built-in agent instructions for the local Memos instance and the
          shared agent memory it mirrors.
        '';
        readOnly = true;
        type = str;
      };
      context = mkOption {
        default = concatStringsSep "\n\n" (map (s: removeSuffix "\n" s) (filter (s: s != "") [
          config.heywoodlh.home.llm.memos.builtinContext
          config.heywoodlh.home.llm.memos.agentContext
        ]));
        description = ''
          Built-in and extra Memos agent instructions, joined for interpolation
          into shared agent context files.
        '';
        readOnly = true;
        type = str;
      };
    };
  };
  unslothType = submodule {
    options = {
      enable = mkOption {
        default = true;
        description = ''
          Install Unsloth Desktop (Linux only; installed with Homebrew on macOS).
        '';
        type = bool;
      };
    };
  };
  apfel-serve = pkgs.writeShellScript "apfel-serve" ''
    /usr/bin/defaults write com.apple.CloudSubscriptionFeatures.optIn "545129924" -bool "true"
    exec ${pkgs.apfel-llm}/bin/apfel --serve
  '';
  unslothApiKey = "${homeDir}/.config/unsloth/api-key";
  unslothModelsPlugin = pkgs.writeText "unsloth-models.js" (replaceStrings ["__UNSLOTH_URL__" "__UNSLOTH_API_KEY_FILE__"] ["http://127.0.0.1:8888/v1" unslothApiKey] (builtins.readFile ./unsloth-models-plugin.js));
  opencodeDiscoveryPlugins = [
    "opencode-dynamic-custom-providers-v2@1.0.0"
    "${unslothModelsPlugin}"
  ];
  opencodeProviders = {
    "m1-mac-mini" = {
      name = "m1-mac-mini";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "http://100.125.243.118:8888/v1";
        apiKey = "{env:M1_MAC_MINI_API_KEY}";
      };
    };
    "juabsd-gptoss" = {
      name = "juabsd-gptoss";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "http://juabsd.barn-banana.ts.net:8017/gptoss/v1";
        apiKey = "{env:JUABSD_OLLAMA_API_KEY}";
      };
    };
    "juabsd-qwen35" = {
      name = "juabsd-qwen35";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "http://juabsd.barn-banana.ts.net:8017/qwen35/v1";
        apiKey = "{env:JUABSD_OLLAMA_API_KEY}";
      };
    };
    "juabsd-vision" = {
      name = "juabsd-vision";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "http://juabsd.barn-banana.ts.net:8017/vision/v1";
        apiKey = "{env:JUABSD_OLLAMA_API_KEY}";
      };
    };
    "juabsd-claris" = {
      name = "juabsd-claris";
      package = "@opencode/ai/providers/openai-compatible";
      settings = {
        baseURL = "http://juabsd.barn-banana.ts.net:49820/v1";
        apiKey = "{env:JUABSD_CLARIS_API_KEY}";
      };
    };
  };
  unslothKey = pkgs.writeShellScriptBin "unsloth-key" ''
    set -euo pipefail
    ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "${unslothApiKey}")"
    ${pkgs.coreutils}/bin/printf 'Unsloth API key: ' >&2
    IFS= read -r key
    ${pkgs.coreutils}/bin/printf '%s\n' "$key" > "${unslothApiKey}"
    ${pkgs.coreutils}/bin/chmod 600 "${unslothApiKey}"
    echo "Wrote ${unslothApiKey}"
  '';
  unslothCheck = pkgs.writeShellScriptBin "unsloth-models-check" ''
    set -uo pipefail
    key=""
    [[ -s "${unslothApiKey}" ]] && key="$(${pkgs.coreutils}/bin/cat "${unslothApiKey}")"
    [[ -n "''${UNSLOTH_API_TOKEN:-}" ]] && key="$UNSLOTH_API_TOKEN"
    auth=()
    [[ -n "$key" ]] && auth=(-H "Authorization: Bearer $key")
    bases=("''${1:-http://127.0.0.1:8888/v1}")
    [[ -z "''${1:-}" ]] && bases+=(http://127.0.0.1:8000/v1)
    for base in "''${bases[@]}"
    do
      echo "== ''${base%/}/models"
      body="$(${pkgs.curl}/bin/curl -sS -m 5 -w '\n%{http_code}' "''${auth[@]}" "''${base%/}/models")"
      code="''${body##*$'\n'}"
      json="''${body%$'\n'*}"
      echo "HTTP $code"
      [[ "$code" == "200" ]] || continue
      printf '%s' "$json" | ${pkgs.jq}/bin/jq -r '.data[]? | "\(.id)  \(.display_name // "")"'
    done
  '';
  memosSyncPy = pkgs.writeText "memos-sync.py" ''
    import argparse
    import json
    import re
    import sys
    import urllib.request
    from pathlib import Path

    parser = argparse.ArgumentParser()
    parser.add_argument("--local-url", required=True)
    parser.add_argument("--remote-url", default="")
    args = parser.parse_args()

    cfg = Path.home() / ".config" / "memos"
    remote = args.remote_url.strip() or (
        (cfg / "url").read_text().strip() if (cfg / "url").is_file() else ""
    )
    local = args.local_url.rstrip("/")
    marker_re = re.compile(r"memos-sync:(\S+)")


    def read(name: str) -> str:
        path = cfg / name
        return path.read_text().strip() if path.is_file() else ""


    def api(url: str, path: str, token: str = "", body: dict | None = None):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(f"{url}{path}", data=data, method="POST" if data else "GET")
        if token:
            req.add_header("Authorization", f"Bearer {token}")
        if data is not None:
            req.add_header("Content-Type", "application/json")
        with urllib.request.urlopen(req, timeout=8) as res:
            return json.loads(res.read().decode())


    token = read("local-token")
    if not token:
        print("memos-sync: no local token; run memos-setup for the local instance", file=sys.stderr)
        sys.exit(0)

    if not remote:
        print("memos-sync: no remote instance configured; nothing to mirror", file=sys.stderr)
        sys.exit(0)

    try:
        remote_memos = api(remote, "/api/memos?pageSize=200").get("memos", [])
        local_memos = api(local, "/api/memos?pageSize=200", token).get("memos", [])
    except Exception as err:
        print(f"memos-sync: {err}", file=sys.stderr)
        sys.exit(0)

    present = set()
    for memo in local_memos:
        present.update(marker_re.findall(memo.get("content", "")))

    added = 0
    for memo in remote_memos:
        name = memo.get("name", "")
        content = memo.get("content", "")
        if not name or memo.get("visibility") != "PUBLIC" or name in present or "memos-sync:" in content:
            continue
        body = {
            "content": f"{content}\n\n<!-- memos-sync:{name} -->",
            "visibility": "PUBLIC",
        }
        try:
            api(local, "/api/memos", token, body)
            added += 1
        except Exception as err:
            print(f"memos-sync: failed to mirror {name}: {err}", file=sys.stderr)

    print(f"memos-sync: mirrored {added} memo(s)")
  '';
  memosSync = pkgs.writeShellScript "memos-sync" ''
    exec ${pkgs.python3}/bin/python ${memosSyncPy} --local-url "http://${cfg.memos.address}:${toString cfg.memos.port}" --remote-url "${cfg.memos.remoteUrl}"
  '';
  codexType = submodule {
    options = {
      enable = mkOption {
        default = true;
        description = ''
          Configure Codex.
        '';
        type = bool;
      };
      extraConf = mkOption {
        default = {};
        description = ''
          Extra configuration of `programs.codex.settings`.
        '';
        type = attrs;
      };
    };
  };
  opencodeType = submodule {
    options = {
      enable = mkOption {
        default = true;
        description = ''
          Configure OpenCode.
        '';
        type = bool;
      };
      extraConf = mkOption {
        default = {};
        description = ''
          Extra configuration of `programs.opencode.settings`.
        '';
        type = attrs;
      };
    };
  };
in {
  options = {
    heywoodlh.home.llm = {
      enable = mkOption {
        default = false;
        description = ''
          Enable heywoodlh llm configuration.
        '';
        type = bool;
      };
      context = mkOption {
        default = "";
        description = ''
          Extra agent instructions added to the shared agent context files used
          by coding harnesses.
        '';
        type = str;
      };
      agentsFile = mkOption {
        default = agentsFile;
        defaultText = literalExpression ''"the generated AGENTS.md"'';
        description = ''
          Generated agent context file, installed for every coding harness this
          module configures and available to modules that provide their own.
        '';
        readOnly = true;
        type = package;
      };
      unsloth = mkOption {
        default = {};
        description = "Unsloth Desktop configuration.";
        type = unslothType;
      };
      apfel = mkOption {
        default = false;
        description = "Enable Apple Foundation Models through Apfel on macOS.";
        type = bool;
      };
      opencode = mkOption {
        default = {};
        description = "Enable local OpenCode configuration.";
        type = opencodeType;
      };
      codex = mkOption {
        default = {};
        description = "Enable Codex configuration.";
        type = codexType;
      };
      memos = mkOption {
        default = {};
        description = "Local Memos instance for agent memory.";
        type = memosType;
      };
    };
  };
  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.apfel || stdenv.hostPlatform.isDarwin;
        message = "heywoodlh.home.llm.apfel is only supported on macOS.";
      }
    ];

    home.packages = with pkgs;
      [
        socat
        ripgrep
      ]
      ++ lib.optionals (stdenv.hostPlatform.isLinux) [
        bubblewrap
      ]
      ++ lib.optionals (cfg.unsloth.enable && pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64 && pkgs ? unsloth-desktop) [
        pkgs.unsloth-desktop
      ]
      ++ lib.optionals (cfg.unsloth.enable) [
        unslothKey
        unslothCheck
      ]
      ++ lib.optionals (cfg.apfel) [
        apfel-llm
      ];

    heywoodlh.home.helix.ai = true;

    programs.codex = {
      enable = true;
      enableMcpIntegration = true;
      settings =
        {
          features = {
            streamable_shell = true;
            rmcp_client = true;
            unified_exec = true;
            view_image_tool = true;
            shell_tool = true; # enable `/shell`
            apply_patch_freeform = true; # freeform patch syntax
          };
          history = {
            persistence = "save-all";
          };
          shell_environment_policy = {
            "inherit" = "all";
            "set" = {
              CODEX_AGENT = "1";
            };
          };
          sandbox_mode = "workspace-write";
          sandbox_workspace_write = {
            writable_roots = [
              "${homeDir}/.cache/sccache"
              "${homeDir}/.cache/nix"
              "/nix"
              "/nix/var/nix"
              "${homeDir}/.cache/pre-commit"
              # Allow Codex sandboxed pre-commit runs to write their hook log.
              "${homeDir}/.cache/pre-commit/pre-commit.log"
            ];
            network_access = true;
            exclude_tmpdir_env_var = false;
            exclude_slash_tmp = false;
          };
        }
        // cfg.codex.extraConf;
    };

    launchd.agents.apfel = {
      enable = cfg.apfel;
      config = {
        ProgramArguments = [
          "${apfel-serve}"
        ];
        RunAtLoad = true;
        KeepAlive = true;
      };
    };

    home.activation.memos-local-data = mkIf cfg.memos.enable ''
      ${pkgs.coreutils}/bin/mkdir -p "${cfg.memos.dataDir}"
    '';

    launchd.agents.memos = mkIf (cfg.memos.enable && stdenv.hostPlatform.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = [
          "${cfg.memos.package}/bin/memos"
          "--addr"
          cfg.memos.address
          "--port"
          (toString cfg.memos.port)
        ];
        EnvironmentVariables = {
          MEMOS_DATA = cfg.memos.dataDir;
          MEMOS_DRIVER = "sqlite";
        };
        RunAtLoad = true;
        KeepAlive = true;
      };
    };

    systemd.user.services.memos = mkIf (cfg.memos.enable && stdenv.hostPlatform.isLinux) {
      Unit = {
        Description = "Local Memos instance";
        After = ["network.target"];
      };
      Install.WantedBy = ["default.target"];
      Service = {
        ExecStart = "${cfg.memos.package}/bin/memos --addr ${cfg.memos.address} --port ${toString cfg.memos.port}";
        Environment = [
          "MEMOS_DATA=${cfg.memos.dataDir}"
          "MEMOS_DRIVER=sqlite"
        ];
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    systemd.user.services.memos-sync = mkIf (cfg.memos.enable && stdenv.hostPlatform.isLinux) {
      Unit = {
        Description = "Mirror public Memos into the local instance";
        After = ["memos.service"];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${memosSync}";
      };
    };

    systemd.user.timers.memos-sync = mkIf (cfg.memos.enable && stdenv.hostPlatform.isLinux) {
      Unit.Description = "Periodic Memos mirror";
      Timer = {
        OnBootSec = "2min";
        OnUnitActiveSec = "5min";
      };
      Install.WantedBy = ["timers.target"];
    };

    launchd.agents.memos-sync = mkIf (cfg.memos.enable && stdenv.hostPlatform.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = ["${memosSync}"];
        RunAtLoad = true;
        StartInterval = 300;
      };
    };

    programs.opencode = optionalAttrs (cfg.opencode.enable) {
      enable = cfg.opencode.enable;
      settings =
        cfg.opencode.extraConf
        // {
          plugins = (cfg.opencode.extraConf.plugins or []) ++ opencodeDiscoveryPlugins;
          providers = (cfg.opencode.extraConf.providers or {}) // opencodeProviders;
        };
    };

    home.file.".config/opencode/plugins/unsloth-models.js" = mkIf cfg.unsloth.enable {
      source = unslothModelsPlugin;
    };

    home.activation.llm-agent-context = lib.hm.dag.entryAfter ["writeBoundary" "linkGeneration"] ''
      (
        set -euo pipefail
        begin='<!-- heywoodlh.home.llm:begin -->'
        end='<!-- heywoodlh.home.llm:end -->'
        for rel in ${escapeShellArgs agentsPaths}
        do
          file="$HOME/$rel"
          dir="$(${pkgs.coreutils}/bin/dirname "$file")"
          ${pkgs.coreutils}/bin/mkdir -p "$dir"
          [[ -f "$file" ]] || ${pkgs.coreutils}/bin/touch "$file"
          tmp="$(${pkgs.coreutils}/bin/mktemp "$dir/.agents.XXXXXX")"
          trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
          ${pkgs.gawk}/bin/awk -v b="$begin" -v e="$end" \
            '$0 == b {skip = 1; next} $0 == e {skip = 0; next} !skip' "$file" > "$tmp"
          if [[ -s "$tmp" ]]
          then
            ${pkgs.coreutils}/bin/printf '\n' >> "$tmp"
          fi
          ${pkgs.coreutils}/bin/printf '%s\n' "$begin" >> "$tmp"
          ${pkgs.coreutils}/bin/cat ${agentsFile} >> "$tmp"
          ${pkgs.coreutils}/bin/printf '%s\n' "$end" >> "$tmp"
          ${pkgs.coreutils}/bin/mv -f "$tmp" "$file"
          trap - EXIT
        done
      )
    '';
  };
}
