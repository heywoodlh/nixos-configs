{
  config,
  lib,
  pkgs,
  myPkgs,
  ...
}:
with lib; let
  homeDir = config.home.homeDirectory;
  op-wrapper = "${myPkgs.op-wrapper}/bin/op-wrapper";
  llmContext = config.heywoodlh.home.llm.context;
  memosContext = concatStringsSep "\n\n" (map (s: removeSuffix "\n" s) (filter (s: s != "") [
    config.heywoodlh.home.llm.memos.builtinContext
    config.heywoodlh.home.llm.memos.agentContext
  ]));
  memoryContext = ''
    ${optionalString (llmContext != "") ''
      ## Agent Instructions

      ${llmContext}
    ''}
    ## Memory (Memos)

    Durable memory shared by all of my coding agents lives in Memos at
    ${memosRemoteUrl}. At the start of a task, check it for relevant notes.
    When you learn something worth keeping (project conventions, decisions,
    gotchas), write a memo there with `memo "..."` (or POST with
    `"visibility": "PUBLIC"`); never leave a memo private, because other agents
    read it without authentication.

    NEVER store secrets, credentials, tokens, passwords, private personal data,
    or anything that would be harmful if public. The instance and every memo
    written by agents are world-readable by design.

    Memos requires authentication for writes. Credentials live in the
    `agents` 1Password vault (item `memos`); run `memos-setup [URL]` to mint a
    token and write the local token file. Never print the token.

    ${memosContext}

    ## Skills

    Shared skills live in Memos as public memos tagged `#skill`. The `skills`
    MCP server (`get_skill`, `list_skills`) serves them from remote Memos, with
    the local instance as a fallback. To save a reusable procedure, call
    `propose_skill`; it writes a `#skill-proposal` memo to both Memos instances
    and I approve it by changing the tag.
  '';
  memosRemoteUrl = "http://memos.barn-banana.ts.net";
  opAgentsTokenFile = "${homeDir}/.config/op-agents/service-account-token";
  opAgents = pkgs.writeShellScript "op-agents" ''
    if [[ -s "${opAgentsTokenFile}" ]]
    then
      export OP_SERVICE_ACCOUNT_TOKEN="$(${pkgs.coreutils}/bin/cat "${opAgentsTokenFile}")"
    fi
    exec ${op-wrapper} "$@"
  '';
  memosTokenFile = "${homeDir}/.config/memos/token";
  memosUrlFile = "${homeDir}/.config/memos/url";
  memosItemId = "hoabal3kgdqnv5bisoruyf75ly";
  memosItemVault = "agents";
  memoCmd = pkgs.writeShellScriptBin "memo" ''
    set -euo pipefail
    url="''${MEMOS_URL:-}"
    if [[ -z "$url" && -s "${memosUrlFile}" ]]
    then
      url="$(${pkgs.coreutils}/bin/cat "${memosUrlFile}")"
    fi
    [[ -z "$url" ]] && url="${memosRemoteUrl}"
    token="''${MEMOS_TOKEN:-}"
    if [[ -z "$token" && -s "${memosTokenFile}" ]]
    then
      token="$(${pkgs.coreutils}/bin/cat "${memosTokenFile}")"
    fi
    if [[ -z "$token" ]]
    then
      token="$(${opAgents} item get "${memosItemId}" --vault "${memosItemVault}" --fields label=token --reveal)"
    fi
    if [[ $# -gt 0 ]]
    then
      content="$*"
    else
      content="$(${pkgs.coreutils}/bin/cat)"
    fi
    [[ -n "''${content//[[:space:]]/}" ]] || { echo "No memo content." >&2; exit 1; }
    body="$(${pkgs.jq}/bin/jq -nc --arg c "$content" '{content: $c, visibility: "PUBLIC"}')"
    ${pkgs.curl}/bin/curl -fsS -m 15 -X POST "$url/api/memos" \
      -H "Authorization: Bearer $token" \
      -H 'Content-Type: application/json' \
      -d "$body" | ${pkgs.jq}/bin/jq -r '"Wrote " + .name'
  '';
  memosSetup = pkgs.writeShellScriptBin "memos-setup" ''
    set -euo pipefail
    url="''${1:-${memosRemoteUrl}}"
    item="hoabal3kgdqnv5bisoruyf75ly"
    vault="agents"
    config_dir="${homeDir}/.config/memos"
    op="${opAgents}"

    if ! $op item get "$item" --vault "$vault" >/dev/null 2>&1
    then
      echo "1Password item $item was not found in the $vault vault." >&2
      exit 1
    fi

    username="$($op item get "$item" --vault "$vault" --fields label=username --reveal)"
    password="$($op item get "$item" --vault "$vault" --fields label=password --reveal)"
    json="${pkgs.jq}/bin/jq"

    signin() {
      ${pkgs.curl}/bin/curl -fsS -m 20 -X POST "$url/api/auth/signin" \
        -H 'Content-Type: application/json' \
        -d "$($json -nc --arg u "$username" --arg p "$password" '{passwordCredentials: {username: $u, password: $p}}')"
    }

    if ! response="$(signin 2>/dev/null)"
    then
      ${pkgs.curl}/bin/curl -fsS -m 20 -X POST "$url/api/users" \
        -H 'Content-Type: application/json' \
        -d "$($json -nc --arg u "$username" --arg p "$password" '{username: $u, password: $p, role: "ADMIN"}')" >/dev/null
      response="$(signin)"
    fi

    access="$(printf '%s' "$response" | $json -r '.accessToken')"
    user="$(printf '%s' "$response" | $json -r '.user.name' | ${pkgs.gnused}/bin/sed 's|^users/||')"
    pat="$(${pkgs.curl}/bin/curl -fsS -m 20 -X POST "$url/api/users/$user/personalAccessTokens" \
      -H "Authorization: Bearer $access" \
      -H 'Content-Type: application/json' \
      -d "$($json -nc --arg parent "users/$user" '{parent: $parent, description: "agent memory", expiresInDays: 0}')" \
      | $json -r '.token')"

    if [[ -z "$pat" || "$pat" == "null" ]]
    then
      echo "Failed to create a Memos access token." >&2
      exit 1
    fi

    $op item edit "$item" --vault "$vault" "token=$pat" >/dev/null
    ${pkgs.coreutils}/bin/mkdir -p "$config_dir"
    token_name="token"
    url_name="url"
    if [[ "$url" == *127.0.0.1* || "$url" == *localhost* ]]
    then
      token_name="local-token"
      url_name="local-url"
    fi
    ${pkgs.coreutils}/bin/printf '%s\n' "$pat" > "$config_dir/$token_name"
    ${pkgs.coreutils}/bin/printf '%s\n' "$url" > "$config_dir/$url_name"
    ${pkgs.coreutils}/bin/chmod 600 "$config_dir/$token_name"
    echo "Memos token for $url stored in 1Password item '$item' and $config_dir/$token_name"
  '';
  sharedAgentsFile = pkgs.writeTextFile {
    name = "AGENTS.md";
    text = ''
      # Agent Context

      This file gives coding agents context about how this user's systems and
      projects are organized. It is installed to both `~/.pi/agent/AGENTS.md`
      and `~/.claude/CLAUDE.md`.

      ## Projects

      All projects live in `~/opt`. Notable ones:

      - `~/opt/nixos-configs`: NixOS, nix-darwin, and home-manager
        configuration for all machines. See `~/opt/nixos-configs/AGENTS.md`
        for its internal layout.
        - `~/opt/nixos-configs/kubernetes`: Kubernetes manifests deployed
          via ArgoCD to the homelab cluster. See
          `~/opt/nixos-configs/kubernetes/AGENTS.md` for its internal
          layout.
      - `~/opt/dockerfiles`: Dockerfile collection for custom container
        images.
      - `~/opt/infrastructure`: infrastructure-as-code, separate from the
        NixOS/Kubernetes configs above.
      - `~/opt/tailscale-acl`: Tailscale ACL policy for the tailnet.
      - `~/opt/cart` / `~/opt/nix-cart`: the "cart" project and its Nix
        packaging.
      - `~/opt/actions`: shared GitHub Actions workflows/definitions.
      - `~/opt/heywoodlh.io`, `~/opt/deconstructingdogma.org`: personal
        websites.
      - `~/opt/forks`: forked upstream repos (e.g. nixpkgs).
      - `~/opt/hermes`, `~/opt/logbash`, `~/opt/spindle-run`: smaller
        personal projects.

      Most of `~/opt` is synced across machines via Syncthing.

      ## Notes

      - `~/Documents/notes-pro`: work/professional notes.
      - `~/Documents/notes-personal`: personal notes.

      Both are synced across machines via Syncthing.

      ## Credentials

      All credentials are stored in 1Password. Never look for or store
      plaintext secrets in these repos — use the `op` CLI (wrapped as
      `op-wrapper` in this user's shell) to fetch secrets at runtime.

      ## Networking

      All of this user's hosts are connected to each other via Tailscale
      (tailnet: `barn-banana.ts.net`). Use `<hostname>.barn-banana.ts.net`
      for cross-host SSH/HTTP access.

      ${memoryContext}
    '';
  };

  lumoApiKey = "${homeDir}/.config/opencode/lumo-api-key";
  lumoSetup = pkgs.writeShellScriptBin "lumo-setup" ''
    set -euo pipefail
    ${pkgs.coreutils}/bin/mkdir -p "${homeDir}/.config/opencode"
    tmp="$(${pkgs.coreutils}/bin/mktemp)"
    trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
    ${op-wrapper} item get qp43o4locdg7gq64nhl5apqcoe --fields api-key --reveal > "$tmp"
    if [[ ! -s "$tmp" ]]
    then
      echo "Unable to read the Lumo API key from 1Password. Run op-unlock first." >&2
      exit 1
    fi
    ${pkgs.coreutils}/bin/chmod 600 "$tmp"
    ${pkgs.coreutils}/bin/mv "$tmp" "${lumoApiKey}"
    trap - EXIT
    echo "Wrote Lumo API key to ${lumoApiKey}"
    if ${pkgs.curl}/bin/curl -fsS -m 10 -H "Authorization: Bearer $(${pkgs.coreutils}/bin/cat "${lumoApiKey}")" http://lumo.barn-banana.ts.net/v1/models > /dev/null
    then
      echo "lumo-tamer reachable at http://lumo.barn-banana.ts.net"
    else
      echo "WARNING: could not reach lumo-tamer; check Tailscale connectivity" >&2
    fi
  '';

  juabsdOllamaApiKey = "${homeDir}/.config/opencode/juabsd-ollama-api-key";
  juabsdClarisApiKey = "${homeDir}/.config/opencode/juabsd-claris-api-key";
  juabsdSetup = pkgs.writeShellScriptBin "juabsd-setup" ''
    set -euo pipefail
    ${pkgs.coreutils}/bin/mkdir -p "${homeDir}/.config/opencode"
    fetch() {
      local field="$1" dest="$2" tmp
      tmp="$(${pkgs.coreutils}/bin/mktemp)"
      trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
      ${op-wrapper} item get 3wjpym5n2cfjupshea2jzcw3gq --reveal --fields "$field" > "$tmp"
      if [[ -z "$(${pkgs.coreutils}/bin/tr -d '[:space:]' < "$tmp")" ]]
      then
        echo "Unable to read $field from 1Password. Run op-unlock first." >&2
        exit 1
      fi
      ${pkgs.coreutils}/bin/chmod 600 "$tmp"
      ${pkgs.coreutils}/bin/mv "$tmp" "$dest"
      trap - EXIT
      echo "Wrote $field to $dest"
    }
    fetch credential "${juabsdOllamaApiKey}"
    fetch claris "${juabsdClarisApiKey}"
  '';
in {
  home.packages = [
    lumoSetup
    juabsdSetup
    memosSetup
    memoCmd
  ];

  home.file = {
    ".codex/AGENTS.md".source = sharedAgentsFile;
    ".claude/CLAUDE.md".source = sharedAgentsFile;
    ".config/opencode/AGENTS.md".source = sharedAgentsFile;
  };

  heywoodlh.home.llm = {
    enable = true;
    memos.remoteUrl = memosRemoteUrl;
    opencode.extraConf.provider =
      {
        lumo = {
          npm = "@ai-sdk/openai-compatible";
          name = "Lumo";
          options = {
            baseURL = "http://lumo.barn-banana.ts.net/v1";
            apiKey = "{file:${lumoApiKey}}";
          };
          models = {
            lumo = {
              name = "lumo";
              tool_call = false;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
            lumo-lite = {
              name = "lumo-lite";
              tool_call = false;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
            lumo-max = {
              name = "lumo-max";
              tool_call = false;
              reasoning = true;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
          };
        };
      }
      // {
        # juabsd's Headscale host serves several OpenAI-compatible endpoints under
        # different paths on port 8017. opencode only reads baseURL from the provider
        # options, so each model carries its own URL via provider.api; leaving the
        # provider-level baseURL unset is what makes that per-model URL take effect.
        "juabsd-ollama" = {
          npm = "@ai-sdk/openai-compatible";
          name = "juabsd-ollama";
          options.apiKey = "{file:${juabsdOllamaApiKey}}";
          models = {
            "inkling-2-mini" = {
              name = "inkling-2-mini";
              id = "inkling-2-mini:26b-a5b-nvfp4";
              options = {
                reasoningEffort = "none";
                think = false;
              };
              provider.api = "http://juabsd.barn-banana.ts.net:8017/gptoss/v1";
              headers.Host = "100.64.0.7";
              tool_call = true;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
            "gpt-oss-120b" = {
              name = "gpt-oss-120b";
              id = "hermes-gpt-oss-120b-64k:latest";
              options.think = false;
              provider.api = "http://juabsd.barn-banana.ts.net:8017/gptoss/v1";
              headers.Host = "100.64.0.7";
              tool_call = true;
              limit = {
                context = 65536;
                output = 8192;
              };
            };
            "qwen3.5" = {
              name = "qwen3.5";
              id = "qwen3.5:9b";
              options.think = false;
              provider.api = "http://juabsd.barn-banana.ts.net:8017/qwen35/v1";
              headers.Host = "100.64.0.7";
              tool_call = true;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
            "qwen3-6-vision" = {
              name = "qwen3-6-vision";
              id = "Qwen/Qwen3.6-35B-A3B";
              options.think = false;
              provider.api = "http://juabsd.barn-banana.ts.net:8017/vision/v1";
              headers.Host = "100.64.0.7";
              attachment = true;
              modalities = {
                input = ["text" "image"];
                output = ["text"];
              };
              tool_call = true;
              limit = {
                context = 32768;
                output = 8192;
              };
            };
          };
        };
        "juabsd-claris" = {
          npm = "@ai-sdk/openai-compatible";
          name = "juabsd-claris";
          options = {
            baseURL = "http://juabsd.barn-banana.ts.net:49820/v1";
            apiKey = "{file:${juabsdClarisApiKey}}";
          };
          models."qwen-3.6-text-only" = {
            name = "qwen-3.6-text-only";
            id = "Qwen/Qwen3.6-35B-A3B";
            options.think = false;
            headers.Host = "100.64.0.1";
            tool_call = true;
            limit = {
              context = 32768;
              output = 8192;
            };
          };
        };
      };
  };
}
