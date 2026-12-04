{
  config,
  lib,
  pkgs,
  myPkgs,
  nixpkgs-edge,
  ...
}:
with lib; let
  system = pkgs.stdenv.hostPlatform.system;
  stdenv = pkgs.stdenv;
  homeDir = config.home.homeDirectory;
  myFish = myPkgs.fish;
  myVim = pkgs.neovim-unwrapped;
  myHelix = myPkgs.helix;
  todomanWrapper = pkgs.writeScriptBin "todo" ''
    ${pkgs.vdirsyncer}/bin/vdirsyncer sync &>/dev/null && ${pkgs.todoman}/bin/todo "$@" | ${pkgs.gnused}/bin/sed 's/⟳//' && ${pkgs.vdirsyncer}/bin/vdirsyncer sync &>/dev/null
  '';
  todoEdit = pkgs.writeScriptBin "todo-edit" ''
    output="$(${pkgs.coreutils}/bin/printf "Summary: \n\n#Due: $(${pkgs.coreutils}/bin/date -d "+1 day" "+%Y-%m-%d") 00:00" | EDITOR='${myHelix}/bin/hx' ${pkgs.moreutils}/bin/vipe)"
    summary="$(${pkgs.coreutils}/bin/printf "$output" | ${pkgs.gnugrep}/bin/grep 'Summary:' | ${pkgs.coreutils}/bin/cut -d ':' -f 2 | ${pkgs.findutils}/bin/xargs | ${pkgs.gnused}/bin/sed 's/  / /g')"
    date="$(${pkgs.coreutils}/bin/printf "$output" | ${pkgs.gnugrep}/bin/grep -E 'Due:' | ${pkgs.coreutils}/bin/cut -d ':' -f 2-3 | ${pkgs.findutils}/bin/xargs)"
    if [ -n "$summary" ]
    then
      if [[ -n $date ]]
      then
        datearg="--due "$date""
        ${todomanWrapper}/bin/todo new $datearg "$summary"
      else
        ${todomanWrapper}/bin/todo new "$summary"
      fi
    fi
  '';
  newsboat_browser_config =
    if stdenv.hostPlatform.isDarwin
    then ''
      browser "open %u"
    ''
    else ''
      browser "${pkgs.xdg-utils}/bin/xdg-open %u"
    '';
  myOpWrapper = myPkgs.op-wrapper;
  edgePkgs = import nixpkgs-edge {
    inherit system;
    config.allowUnfree = true;
  };
  op-wrapper = "${myOpWrapper}/bin/op-wrapper";
  op-backup-script = builtins.fetchurl {
    url = "https://raw.githubusercontent.com/heywoodlh/1password-pass-backup/c938124eff5dddd3aad226a5a5a6ae65441211b7/backup.sh";
    sha256 = "sha256:12cbni566245m513r2w8lng11gzbl148mlnlscwzwbkxhpacwz9d";
  };
  op-backup-dir =
    if stdenv.hostPlatform.isDarwin
    then "${homeDir}/Library/Mobile\\ Documents/com~apple~CloudDocs/password-store"
    else "${homeDir}/.password-store";
  op-backup-dir-no-format =
    if stdenv.hostPlatform.isDarwin
    then "${homeDir}/Library/Mobile Documents/com~apple~CloudDocs/password-store"
    else "${homeDir}/.password-store";
  op-backup = pkgs.writeShellScriptBin "op-backup" ''
    bash ${op-backup-script} l.spencer.heywood@protonmail.com ${op-backup-dir}
  '';
  op-base = ''
    id="$(${op-wrapper} item list | grep -vE '^ID' | ${pkgs.fzf}/bin/fzf --reverse | awk '{print $1}')"
    [[ -z "$id" ]] && exit 0 # exit if no selection was made
  '';
  op-password = pkgs.writeShellScript "op-password" ''
    ${op-base}
    ${op-wrapper} item get "$id" --fields label=password --reveal || true
  '';
  op-otp = pkgs.writeShellScript "op-otp" ''
    ${op-base}
    ${op-wrapper} item get "$id" --otp || true
  '';
  password = pkgs.writeShellScriptBin "passwords" ''
    ${op-password} | ${pkgs.tmux}/bin/tmux loadb -
  '';
  otp = pkgs.writeShellScriptBin "totp" ''
    ${op-otp} | ${pkgs.tmux}/bin/tmux loadb -
  '';
  myPass = pkgs.writeShellScriptBin "pass" ''
    export PASSWORD_STORE_DIR="${op-backup-dir-no-format}"
    ${pkgs.pass.withExtensions (exts: [exts.pass-otp])}/bin/pass $@
  '';
  duo-key-self-setup = pkgs.writeShellScriptBin "duo-key-setup.sh" ''
    ${op-wrapper} item get 6sgj3s3755opehqifusmxxoehy --fields=unix-secret-key --reveal > /tmp/duo.key
    ${op-wrapper} item get 6sgj3s3755opehqifusmxxoehy --fields=unix-integration-key --reveal > /tmp/duo-integration.key
    chmod 600 /tmp/duo*.key
    sudo mv /tmp/duo*.key /root/
    sudo chown -R root:root /root/duo.key
    sudo chown -R root:root /root/duo-integration.key
  '';
  duo-key-remote-setup = pkgs.writeShellScriptBin "duo-key-remote-setup.sh" ''
    set -euo pipefail
    umask 077
    hosts=("homelab" "spencer-router" "yasmin-router" "arlene-router")
    duo_key="$(${pkgs.coreutils}/bin/mktemp)"
    duo_integration_key="$(${pkgs.coreutils}/bin/mktemp)"
    duo_api_host="$(${pkgs.coreutils}/bin/mktemp)"
    cleanup() {
      ${pkgs.coreutils}/bin/rm -f "$duo_key" "$duo_integration_key" "$duo_api_host"
    }
    trap cleanup EXIT
    : "''${DUO_API_HOST:?Set DUO_API_HOST to the Duo Unix API hostname}"
    ${op-wrapper} item get 6sgj3s3755opehqifusmxxoehy --fields=unix-secret-key --reveal > "$duo_key"
    ${op-wrapper} item get 6sgj3s3755opehqifusmxxoehy --fields=unix-integration-key --reveal > "$duo_integration_key"
    printf '%s' "$DUO_API_HOST" > "$duo_api_host"
    for host in "''${hosts[@]}"
    do
      ${pkgs.openssh}/bin/scp "$duo_key" "heywoodlh@''${host}:/tmp/duo.key"
      ${pkgs.openssh}/bin/scp "$duo_integration_key" "heywoodlh@''${host}:/tmp/duo-integration.key"
      ${pkgs.openssh}/bin/scp "$duo_api_host" "heywoodlh@''${host}:/tmp/duo-api-host"
      ${pkgs.openssh}/bin/ssh "heywoodlh@''${host}" \
        'sudo install -o root -g root -m 0600 /tmp/duo.key /root/duo.key && sudo rm -f /tmp/duo.key'
      ${pkgs.openssh}/bin/ssh "heywoodlh@''${host}" \
        'sudo install -o root -g root -m 0600 /tmp/duo-integration.key /root/duo-integration.key && sudo rm -f /tmp/duo-integration.key'
      ${pkgs.openssh}/bin/ssh "heywoodlh@''${host}" \
        'sudo install -o root -g root -m 0600 /tmp/duo-api-host /root/duo-api-host && sudo rm -f /tmp/duo-api-host'
    done
  '';
  docker-compose-txt = pkgs.writeText "docker-compose.yml" ''
    services:
      ubuntu:
        image: docker.io/ubuntu
        #build: .
        restart: unless-stopped
        #network_mode: host
        ports:
          - "5000:5000"
        volumes:
          - ./code:/code
        environment:
          - SOMEVAR="true"
        #depends_on:
          #redis:
        #networks:
          #- mynet
      #redis:
        #image: docker.io/redis
        #restart: unless-stopped
        #networks:
          #- mynet

    #networks:
      #mynet:
  '';
  docker-compose-gen = pkgs.writeShellScriptBin "docker-compose-gen.sh" ''
    [[ -z $1 ]] && printf "Please provide filename.\nUsage: $0 docker-compose.yml\nExiting.\n" && exit 0
    set -ex
    cp ${docker-compose-txt} "$1"
    [[ -f "$1" ]] && chmod +w "$1"
  '';
  altDarwin =
    if system == "aarch64-darwin"
    then "ssh://heywoodlh@intel-mac-vm x86_64-darwin"
    else "ssh://heywoodlh@mac-mini aarch64-darwin"; # MacOS builder on opposite arch
  altLinux =
    if system == "x86_64-linux"
    then "ssh://heywoodlh@ubuntu-arm64 aarch64-linux"
    else "ssh://heywoodlh@homelab x86_64-linux"; # Linux builder on opposite arch
  myBuilders =
    if stdenv.hostPlatform.isDarwin
    then "ssh://heywoodlh@homelab x86_64-linux ; ssh://builder@linux-builder aarch64-linux ; ${altDarwin}"
    else "ssh://heywoodlh@mac-mini aarch64-darwin ; ${altLinux}";
  builder-pop = pkgs.writeShellScriptBin "builders.sh" ''
    set -ex
    # Shell script to populate SSH host keys
    ssh heywoodlh@homelab true
    ssh heywoodlh@mac-mini true
    ssh heywoodlh@ubuntu-arm64 true

    # Populate to root user
    sudo -E ssh heywoodlh@homelab true
    sudo -E ssh heywoodlh@mac-mini true
    sudo -E ssh heywoodlh@ubuntu-arm64 true
  '';
  remote-nix = pkgs.writeShellScriptBin "nix.sh" ''
    ${pkgs.nix}/bin/nix --builders "${myBuilders}" $@
  '';
  system-fetch = pkgs.writeShellScriptBin "neofetch" ''
    ${pkgs.fastfetch}/bin/fastfetch $@
  '';
  test-linux = pkgs.writeText "test-linux.sh" ''
    #!/usr/bin/env -S nix shell "github:nixos/nixpkgs/nixpkgs-unstable#bash" "github:nixos/nixpkgs/nixpkgs-unstable#nix" "github:nixos/nixpkgs/nixpkgs-unstable#attic-client" --command bash
    cd /tmp
    set -e
    # Home-Manager
    if echo "$targets" | grep -q 'home-manager'
    then
      printf "\nTesting Home-Manager build\n"
      nix build "/tmp/nixos-configs#homeConfigurations.heywoodlh.activationPackage" --impure || echo "Failed to build home-manager"
      echo "$targets" | grep -q 'skip-cache' || nix run nixpkgs#attic-client -- push nixos ./result
      rm -f result
    fi
    # Desktop
    if echo "$targets" | grep -q 'nixos-desktop'
    then
      printf "\nTesting NixOS Desktop build\n"
      nixos-rebuild build --flake "/tmp/nixos-configs#nixos-desktop" --impure
      echo "$targets" | grep -q 'skip-cache' || nix run "nixpkgs#attic-client" -- push nixos ./result
      rm -f result

      # Also test Nvidia stuff
      if arch | grep -q x86_64
      then
        printf "\nTesting NixOS Nvidia Desktop build\n"
        nixos-rebuild build --flake "/tmp/nixos-configs#nixos-blade" --impure
        echo "$targets" | grep -q 'skip-cache' || nix run "nixpkgs#attic-client" -- push nixos ./result
        rm -f result
      fi

      # Also test Asahi stuff
      if arch | grep -q aarch64
      then
        printf "\nTesting NixOS Nvidia Desktop build\n"
        nixos-rebuild build --flake "/tmp/nixos-configs#nixos-m1-mac-mini" --impure
        echo "$targets" | grep -q 'skip-cache' || nix run "nixpkgs#attic-client" -- push nixos ./result
        rm -f result
      fi
    fi
    # Server
    if echo "$targets" | grep -q 'nixos-server'
    then
      printf "\nTesting NixOS Server build\n"
      nixos-rebuild build --flake "/tmp/nixos-configs#nixos-server"
      echo "$targets" | grep -q 'skip-cache' || nix run "nixpkgs#attic-client" -- push nixos ./result
      rm -f result
    fi
  '';
  test-darwin = pkgs.writeText "test-darwin.sh" ''
    #!/usr/bin/env -S nix shell "github:nixos/nixpkgs/nixpkgs-unstable#bash" "github:nixos/nixpkgs/nixpkgs-unstable#nix" --command bash
    cd /tmp
    printf "\nTesting Nix-Darwin build\n"
    nix build /tmp/nixos-configs#darwinConfigurations.mac-mini.system
    nix run "nixpkgs#attic-client" -- push nix-darwin ./result
    rm -f result
  '';
  nixos-configs-test = pkgs.writeShellScriptBin "nixos-configs.sh" ''
    [[ "$1" == "--help" ]] && echo "Usage: $0 [home-manager nixos-desktop nixos-server darwin] [--skip-cache]" && exit 0
    [[ -n "$1" ]] && targets="$@"
    [[ -z "$targets" ]] && targets="home-manager nixos-desktop nixos-server darwin"
    if ! echo "$targets" | ${pkgs.gnugrep}/bin/grep -qE 'home-manager|nixos-desktop|nixos-server|darwin'
    then
      echo "No valid targets specified. Please specify at least one of: home-manager, nixos-desktop, nixos-server, darwin -- or omit all arguments."
      exit 1
    fi
    # Script to test nixos-configs
    nixos_configs="$HOME/opt/nixos-configs"
    # Fallback to git repository if local repo not found
    [[ ! -d "$nixos_configs" ]] && rm -rf /tmp/nixos-configs && ${pkgs.git}/bin/git clone https://tangled.org/heywoodlh.io/nixos-configs /tmp/nixos-configs && nixos_configs="/tmp/nixos-configs"
    set -e
    # Test linux
    if echo "$targets" | ${pkgs.gnugrep}/bin/grep -qE 'home-manager|nixos-desktop|nixos-server'
    then
      for server in "nixos-gaming.barn-banana.ts.net" "nixos-m1-mac-mini.barn-banana.ts.net"
      do
        ${pkgs.openssh}/bin/ssh heywoodlh@''${server} sudo rm -rf /tmp/nixos-configs || echo "Failed to remove existing nixos-configs from ''${server}"
        echo "Copying nixos-configs to ''${server}"
        ${pkgs.openssh}/bin/scp -r ''${nixos_configs} heywoodlh@''${server}:/tmp/nixos-configs &>/dev/null || echo "Failed to copy nixos-configs to ''${server}"
        ${pkgs.openssh}/bin/ssh heywoodlh@''${server} sudo rm -f /tmp/test-linux.sh
        ${pkgs.openssh}/bin/scp ${test-linux} heywoodlh@''${server}:/tmp/test-linux.sh
        ${pkgs.openssh}/bin/ssh heywoodlh@''${server} "export targets=\"$targets\" && bash /tmp/test-linux.sh"
      done
    fi

    # Test macOS
    if echo "$targets" | ${pkgs.gnugrep}/bin/grep -qE 'darwin'
    then
      ${pkgs.openssh}/bin/ssh heywoodlh@mac-mini.barn-banana.ts.net sudo rm -rf /tmp/nixos-configs || echo "Failed to remove existing nixos-configs from mac-mini"
      ${pkgs.openssh}/bin/scp -r ''${nixos_configs} heywoodlh@mac-mini.barn-banana.ts.net:/tmp/nixos-configs &>/dev/null || echo "Failed to copy nixos-configs to mac-mini"
      ${pkgs.openssh}/bin/ssh heywoodlh@mac-mini.barn-banana.ts.net sudo rm -f /tmp/test-darwin.sh
      ${pkgs.openssh}/bin/scp ${test-darwin} heywoodlh@mac-mini.barn-banana.ts.net:/tmp/test-darwin.sh
      ${pkgs.openssh}/bin/ssh heywoodlh@mac-mini.barn-banana.ts.net "export targets=\"$targets\" && zsh /tmp/test-darwin.sh"
    fi
  '';
  youtube-dl-mp3 = pkgs.writeShellScriptBin "youtube-dl-mp3" ''
    ${pkgs.nix}/bin/nix run "github:nixos/nixpkgs/nixpkgs-unstable#yt-dlp" -- -t mp3 "$@"
  '';
  carbonyl = pkgs.writeShellScriptBin "carbonyl" ''
    ${pkgs.docker}/bin/docker volume create carbonyl &>/dev/null || true
    ${pkgs.docker}/bin/docker run --rm -it -v carbonyl:/carbonyl/data docker.io/fathyb/carbonyl $@
  '';
  attic-setup = pkgs.writeShellScriptBin "attic-setup" ''
    mkdir -p ~/.config/attic
    [[ -e "$HOME/.config/attic/config.toml" ]] || ${op-wrapper} read 'op://Kubernetes/za3oirjkd6ehdlnzvisb445hga/normal-config' > ~/.config/attic/config.toml
  '';
  myProxychains = pkgs.writeShellScriptBin "proxychains" ''
    ${pkgs.proxychains-ng}/bin/proxychains4 -q "$@"
  '';
  wake-spencer-gaming-pc = pkgs.writeShellScriptBin "wake-spencer-gaming-pc.sh" ''
    ${pkgs.openssh}/bin/ssh spencer-router.barn-banana.ts.net /opt/public/wake-spencer-gaming.sh
  '';
  wake-sarah-gaming-pc = pkgs.writeShellScriptBin "wake-sarah-gaming-pc.sh" ''
    ${pkgs.openssh}/bin/ssh spencer-router.barn-banana.ts.net /opt/public/wake-sarah-gaming.sh
  '';
  tangledSync = pkgs.callPackage ../pkgs/tangled-sync.nix {};
  tangledSyncWrapper = pkgs.writeShellScriptBin "tangled-sync.sh" ''
    ${tangledSync}/bin/tangled-sync.sh
    # Push all branches and tags
    git push origin --all
    git push origin --tags
  '';
  memosLocal = config.heywoodlh.home.llm.memos;
  memoryContext = ''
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
    ${optionalString memosLocal.enable ''
      A localhost-only instance also runs at http://${memosLocal.address}:${toString memosLocal.port}.
      Prefer it for memory reads and writes, and keep it in sync with the
      shared instance when a memo matters across machines. Public memos from
      the shared instance are mirrored into it every five minutes. Even on
      loopback the API requires a bearer token; read it from
      ~/.config/memos/local-token (written by `memos-setup` with the local URL).
    ''}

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
  aercCred = pkgs.writeShellScript "cred.sh" ''
    mkdir -p ~/.config/aerc

    # Remove file if empty
    [[ -s ~/.config/aerc/protonmail.txt ]] || rm -f ~/.config/aerc/protonmail.txt

    if [[ ! -e ~/.config/aerc/protonmail.txt ]]
    then
      ${op-wrapper} read 'op://Personal/7xgfk5ve2zeltpeyglwephqtsq/bridge' > ~/.config/aerc/protonmail.txt
    fi
    if [[ -e ~/.config/aerc/protonmail.txt ]]
    then
      cat ~/.config/aerc/protonmail.txt
    else
      echo "Unable to populate credentials. Exiting."
      exit 1
    fi
  '';
  wguCred = pkgs.writeShellScript "wgu-cred.sh" ''
    mkdir -p ~/.config/aerc

    [[ -s ~/.config/aerc/wgu.txt ]] || rm -f ~/.config/aerc/wgu.txt

    if [[ ! -e ~/.config/aerc/wgu.txt ]]
    then
      ${op-wrapper} read 'op://Personal/5oqda5e5mytllayfjncbr7zogu/password' > ~/.config/aerc/wgu.txt
    fi
    if [[ -e ~/.config/aerc/wgu.txt ]]
    then
      cat ~/.config/aerc/wgu.txt
    else
      echo "Unable to populate WGU credentials. Exiting."
      exit 1
    fi
  '';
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

  soloistWrapper = pkgs.writeShellScriptBin "soloist" ''
    set -euo pipefail
    credentials="${config.heywoodlh.home.spotify-soloist.credentialsFile}"
    if [[ ! -s "$credentials" ]]
    then
      ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$credentials")"
      tmp="$(${pkgs.coreutils}/bin/mktemp)"
      trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
      ${op-wrapper} item get leuhmz7uins37a44yh7zugdylu --fields soloist-api-key --reveal > "$tmp"
      ${pkgs.coreutils}/bin/chmod 600 "$tmp"
      ${pkgs.coreutils}/bin/mv "$tmp" "$credentials"
      trap - EXIT
    fi
    ${
      if stdenv.hostPlatform.isDarwin
      then ''
        /bin/launchctl kickstart -k "gui/$(/usr/bin/id -u)/org.nix-community.home.spotify-soloist"
      ''
      else ''
        ${pkgs.systemd}/bin/systemctl --user restart spotify-soloist.service
      ''
    }
  '';
  iambClearcache = pkgs.writeShellScriptBin "iamb-clearcache" ''
    pkill -9 iamb &>/dev/null || true
    rm -rf "$HOME/.cache/iamb/profiles/heywoodlh/sqlite"
    rm -f "$HOME/.local/share/iamb/profiles/heywoodlh/sqlite/matrix-sdk-state.sqlite3"*
  '';
in {
  # Packages I need installed on every system
  home.packages =
    (with pkgs; [
      _1password-cli
      act
      attic-client
      attic-setup
      bind
      carbonyl
      claude-code
      coreutils
      curl
      docker-compose-gen
      dos2unix
      file
      findutils
      fzf
      gcc
      github-copilot-cli
      gitleaks
      gnupg
      gnumake
      gnused
      go
      htop
      inetutils
      jq
      k9s
      kubectl
      kubernetes-helm
      lefthook
      less
      libarchive
      msedit
      nixd
      nixfmt
      nmap
      openssl
      pciutils
      pwgen
      python3
      screen
      tcpdump
      tree
      unzip
      vdirsyncer
      zip
      git-lfs
      myPkgs.tmux
      myFish # For non-nix use-cases
      todomanWrapper
      todoEdit
      password
      otp
      op-backup
      duo-key-self-setup
      duo-key-remote-setup
      builder-pop
      remote-nix
      system-fetch
      nixos-configs-test
      youtube-dl-mp3
      myProxychains
      wake-spencer-gaming-pc
      wake-sarah-gaming-pc
      myOpWrapper
      lumoSetup
      juabsdSetup
      memosSetup
      memoCmd
      tangledSyncWrapper
      iambClearcache
    ])
    ++ lib.optional config.heywoodlh.home.spotify-soloist.enable soloistWrapper;

  # Enable password-store
  programs.password-store = {
    enable = true;
    package = myPass;
    settings = {
      PASSWORD_STORE_DIR = "${op-backup-dir-no-format}";
    };
  };

  home.file."tmp/.placeholder.txt" = {
    text = "";
  };

  # Shared agent context, used by multiple AI coding tools
  home.file = {
    ".codex/AGENTS.md".source = sharedAgentsFile;
    ".claude/CLAUDE.md".source = sharedAgentsFile;
    ".config/opencode/AGENTS.md".source = sharedAgentsFile;
  };

  # Enable nix-direnv
  home.file.".config/direnv/direnvrc" = {
    text = ''
      source ${pkgs.nix-direnv}/share/nix-direnv/direnvrc
    '';
  };

  home.file."share/redirector.json" = {
    text = import ./share/redirector.json.nix;
  };
  home.file."share/vimium-options.json" = {
    text = import ./share/vimium-options.json.nix;
  };

  # 1Password CLI wrapper
  home.file."bin/op-wrapper.sh" = {
    executable = true;
    source = op-wrapper;
  };

  home.file."bin/op" = {
    enable = true;
    executable = true;
    source = op-wrapper;
  };

  home.file.".config/fish/machine.fish".text = ''
    function ssh-unlock
      set -gx SSH_AUTH_SOCK "$HOME/.ssh/agent.sock"
      if ! ${pkgs.ps}/bin/ps -fjH -u $USER | ${pkgs.gnugrep}/bin/grep ssh-agent | ${pkgs.gnugrep}/bin/grep -q "$HOME/.ssh/agent.sock" &> /dev/null
          mkdir -p $HOME/.ssh
          rm -f $HOME/.ssh/agent.sock &> /dev/null
          eval $(${pkgs.openssh}/bin/ssh-agent -t 4h -c -a "$HOME/.ssh/agent.sock") &> /dev/null || true
      else
          # Start ssh-agent if old process exists but socket file is gone
          # Or if SSH_AUTH_SOCK != $HOME/.ssh/agent.sock
          if ! test -e $HOME/.ssh/agent.sock || test "$SSH_AUTH_SOCK" != "$HOME/.ssh/agent.sock"
            # Kill old ssh-agent process
            ${pkgs.procps}/bin/pkill -9 ssh-agent &> /dev/null || true
            eval $(${pkgs.openssh}/bin/ssh-agent -t 4h -c -a "$HOME/.ssh/agent.sock") &> /dev/null || true
          end
      end
      ${op-wrapper} read 'op://Personal/rlt3q545cf5a4r4arhnb4h5qmi/private_key' | ${pkgs.openssh}/bin/ssh-add -t 4h -
    end
  '';

  home.file.".kube/config".text = ''
    apiVersion: v1
    clusters:
    - cluster:
        insecure-skip-tls-verify: true
        server: https://homelab.barn-banana.ts.net:6443
      name: k3s
    contexts:
    - context:
        cluster: k3s
        user: k3s
      name: k3s
    current-context: k3s
    kind: Config
    preferences: {}
    users:
    - name: k3s
      user:
        exec:
          apiVersion: client.authentication.k8s.io/v1beta1
          command: ${op-wrapper}
          args:
          - read
          - "op://Kubernetes/s5dqdxlxnvhvdnq4pbyzg22swa/user-data"
          env: null
          provideClusterInfo: false
  '';

  programs.newsboat = {
    enable = true;
    package =
      if pkgs.stdenv.hostPlatform.isDarwin
      then null
      else pkgs.newsboat;
    extraConfig = ''
      urls-source "miniflux"
      miniflux-url "http://miniflux"
      miniflux-login "heywoodlh"
      miniflux-passwordeval "${op-wrapper} read 'op://Kubernetes/3jdvjlmc67dfngycergck6ikxq/password'"

      # general settings
      auto-reload yes
      max-items 50
      ${newsboat_browser_config}

      # unbind keys
      unbind-key j
      unbind-key k
      unbind-key J
      unbind-key K

      # vim keybindings
      bind-key j down
      bind-key k up
      bind-key l open
      bind-key h quit

      # solarized
      color background         default   default
      color listnormal         default   default
      color listnormal_unread  default   default
      color listfocus          black     cyan
      color listfocus_unread   black     cyan
      color info               default   black
      color article            default   default

      # highlights
      highlight article "^(Title):.*$" blue default
      highlight article "https?://[^ ]+" red default
      highlight article "\\[image\\ [0-9]+\\]" green default
    '';
  };

  # config.fish
  home.file.".config/fish/config.fish" = {
    enable = true;
    text = let
      atuinConfig = pkgs.writeText "" ''
        auto_sync = true
        update_check = true
        sync_address = "http://atuin:8888"
        enter_accept = false
      '';
      atuinConfigDir = pkgs.stdenv.mkDerivation {
        name = "atuinConfigDir";
        builder = pkgs.bash;
        args = ["-c" "${pkgs.coreutils}/bin/mkdir -p $out/atuin; ${pkgs.coreutils}/bin/cp ${atuinConfig} $out/atuin/config.toml;"];
      };
    in ''
      # Ensure nix-profile in PATH
      set -g PATH "$HOME/.nix-profile/bin" $PATH

      # Atuin
      set -g PATH "${edgePkgs.atuin}/bin" $PATH
      set -gx ATUIN_CONFIG_DIR "${atuinConfigDir}/atuin"
      ${edgePkgs.atuin}/bin/atuin init fish --disable-up-arrow | source

      # Delete invalid session.sh file if exists
      if test -e $HOME/.1password/session.sh
          ${pkgs.gnugrep}/bin/grep -iqE '^OP_SESSION' $HOME/.1password/session.sh || rm -f $HOME/.1password/session.sh
      end

      # Remove all 1Password session variables
      function op-clear
        set --erase (set | ${pkgs.gnugrep}/bin/grep "OP_SESSION_" | ${pkgs.coreutils}/bin/cut -d' ' -f1) &>/dev/null || true
      end

      function vultr-unlock
        export VULTR_API_KEY="$(${op-wrapper} read 'op://Personal/dr4b7omthk7nmwkzbe3nwkrhka/api_key')"
      end

      function github-unlock
        set -gx NIX_CONFIG "access-tokens = github.com=$(${op-wrapper} item get github.com/heywoodlh --fields=access-token --reveal)"
      end

      function opencode
        if not test -s "$HOME/.config/opencode/lumo-api-key"
          lumo-setup
        end
        if not test -s "${juabsdOllamaApiKey}"; or not test -s "${juabsdClarisApiKey}"
          juabsd-setup
        end
        command opencode $argv
      end

      function lnav
        kubectl exec -it -n monitoring $(kubectl get pods -n monitoring | grep -i lnav | head -1 | awk '{print $1}') -- env TERM="screen-256color" lnav /logs $argv
      end

      export EDITOR="hx"
      export VISUAL="hx"

      # Config file that gets loaded very last
      test -e ~/.config/fish/override.fish && source ~/.config/fish/override.fish || true

      # Copilot chat
      function chat
        GITHUB_TOKEN=$(${op-wrapper}/bin/op-wrapper item get 'pym6vduaunymq6cokn35kupxky' --fields label=copilot --reveal) ${homeDir}/.nix-profile/bin/chat
      end
    '';
  };

  # vdirsyncer
  home.file.".config/vdirsyncer/config" = {
    enable = true;
    text = ''
      [general]
      status_path = "${homeDir}/.config/vdirsyncer/status/"

      ## Calendar/Reminders

      [pair icloud_calendar]
      a = "apple_local"
      b = "apple_remote"
      collections = ["from b", "from a"]

      [storage apple_local]
      type = "filesystem"
      path = "~/.todo/apple"
      fileext = ".ics"

      # Reminder, this is not the iOS-provided iCloud integration
      # All devices (i.e. Apple devices) who want to see this should be using caldav
      [storage apple_remote]
      type = "caldav"
      item_types = ["VTODO"]
      url = "https://caldav.icloud.com"
      username.fetch = ["shell", "${op-wrapper} item get 'zu6wuwgrlv42ngwchxs2vt75wq' --fields label=username --reveal"]
      password.fetch = ["shell", "${op-wrapper} item get 'zu6wuwgrlv42ngwchxs2vt75wq' --fields label=app-password --reveal"]

      ## Contacts

      [pair icloud_contacts]
      a = "apple_remote_contacts"
      b = "apple_local_contacts"
      collections = [["icloud_contacts", "card", "main"]]
      conflict_resolution = "a wins"
      metadata = ["displayname"]

      [storage apple_local_contacts]
      type = "filesystem"
      path = "~/.contacts/apple"
      fileext = ".vcf"

      [storage apple_remote_contacts]
      type = "carddav"
      url = "https://contacts.icloud.com"
      username.fetch = ["shell", "${op-wrapper} item get 'zu6wuwgrlv42ngwchxs2vt75wq' --fields label=username --reveal"]
      password.fetch = ["shell", "${op-wrapper} item get 'zu6wuwgrlv42ngwchxs2vt75wq' --fields label=app-password --reveal"]
    '';
  };

  # todoman
  home.file.".config/todoman/config.py" = {
    enable = true;
    text = ''
      path = "~/.todo/apple/*"
      date_format = "%Y-%m-%d"
      time_format = "%H:%M"
      default_list = "20D38BB7-DC41-4D9A-A207-5ECD392A77BF" # personal
      default_due = 0
      default_command = "list --sort created_at --no-reverse"
    '';
  };

  # aerc wrapper
  home.file."bin/aerc" = {
    executable = true;
    text = ''
      #!/${pkgs.fish}/bin/fish
      ${pkgs.aerc}/bin/aerc "$argv"
    '';
  };

  home.file.".config/khard/khard.conf".text = ''
    [addressbooks]
    [[personal]]
    path = ~/.contacts/apple/main
  '';

  home.file.".ssh/config".text = let
    # Lazy: assume I'm either on Apple Silicon MacOS or Intel Linux
    altBuilder =
      if stdenv.hostPlatform.isLinux
      then "ubuntu-arm64"
      else "intel-mac-vm";
    authSock =
      if stdenv.hostPlatform.isLinux
      then "${homeDir}/.ssh/agent.sock"
      else "${homeDir}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"; # always assume 1password on MacOS
    builders =
      if stdenv.hostPlatform.isLinux
      then "mac-mini intel-mac-vm ${altBuilder}"
      else "homelab ubuntu-arm64 ${altBuilder}";
  in ''
    # User-wide SSH config for nix builders
    Host ${builders}
      IdentityAgent "${authSock}"

    # TODO figure out how to make tangled happy with 1password
    Host tangled.org
      IdentityAgent "${homeDir}/.ssh/agent.sock"

    # Respect SSH_AUTH_SOCK var
    Host *
      IdentityAgent SSH_AUTH_SOCK
  '';
  nix.settings.builders = myBuilders;

  programs.neovim = {
    enable = true;
    package = myVim;
    vimAlias = true;
    viAlias = true;
    vimdiffAlias = true;
    withPython3 = false;
    withRuby = false;
  };

  heywoodlh.home.docker-credential-1password.enable = true;
  heywoodlh.home.spotify.enable = true;

  home.file.".config/browsh/config.toml".text = ''
    browsh_supporter = "♥"
    default_search_engine_base = "https://lite.duckduckgo.com/lite/?q="

    [firefox]
    path = "${pkgs.firefox}/bin/firefox"
  '';

  # Proxychains configs
  home.file.".proxychains/proxychains.conf" = {
    enable = true;
    text = ''
      strict_chain
      proxy_dns
      quiet_mode
      remote_dns_subnet 224
      tcp_read_time_out 15000
      tcp_connect_time_out 8000
      localnet 127.0.0.0/255.0.0.0
      [ProxyList]
      socks5 10.64.0.1 1080
    '';
  };

  # gh-dash setup by heywoodlh.home.github-cli module
  # only setting stuff here I don't want in module
  programs.gh-dash.settings.repoPaths = {
    "heywoodlh/nixos-configs" = "~/opt/nixos-configs";
    "heywoodlh/dockerfiles" = "~/opt/dockerfiles";
    "heywoodlh/cart" = "~/opt/cart";
    "heywoodlh/infrastructure" = "~/opt/infrastructure";
    "heywoodlh/tailscale-acl" = "~/opt/tailscale-acl";
    "NixOS/nixpkgs" = "~/opt/nixpkgs";
  };

  programs.codex.settings.projects = {
    "${homeDir}/opt/nixos-configs".trust_level = "trusted";
    "${homeDir}/opt/nixpkgs".trust_level = "trusted";
    "${homeDir}/opt/dockerfiles".trust_level = "trusted";
    "${homeDir}/opt/actions".trust_level = "trusted";
    "${homeDir}/opt/infrastructure".trust_level = "trusted";
    "${homeDir}/opt/cart".trust_level = "trusted";
    "${homeDir}/opt/tailscale-acl".trust_level = "trusted";
  };

  home.file."opt/.stignore".text = ''
    nixpkgs/**
    forks/nixpkgs/**
    result/**
    .direnv/**
  '';

  services.syncthing.settings = {
    folders = {
      "opt" = {
        devices = [
          "k8s"
        ];
        id = "opt";
        path = "${homeDir}/opt";
      };
      "Pictures" = {
        devices = [
          "k8s"
        ];
        id = "pictures";
        path = "${homeDir}/Pictures";
      };
      "notes-personal" = {
        devices = [
          "k8s"
        ];
        id = "notes-personal";
        path = "${homeDir}/Documents/notes-personal";
      };
      "notes-pro" = {
        devices = [
          "k8s"
        ];
        id = "notes-pro";
        path = "${homeDir}/Documents/notes-pro";
      };
    };
    devices = {
      k8s = {
        addresses = [
          "tcp://syncthing.barn-banana.ts.net:22000"
        ];
        id = "6HE3ZO4-PWG4ZYB-EQHAED7-ELFI5AL-25WRYGV-BK6ZBJM-6IWVZRL-6ADQCQD";
      };
    };
  };

  programs.opencode.themes.stylix.theme.background = mkForce {
    dark = "none";
    light = "none";
  };

  programs.iamb = {
    enable = true;
    package = edgePkgs.iamb;
    settings = {
      default_profile = "heywoodlh";
      layout.style = "new";
      macros = {
        "insert" = {
          "<C-k>" = "<Esc>:chats<Enter>";
        };
        "normal|visual" = {
          "<C-k>" = ":chats<Enter>";
        };
      };
      settings = {
        username_display = "displayname";
        notifications.enabled = false;
        state_event_display = false;
      };
      profiles.heywoodlh = {
        user_id = "@heywoodlh:beeper.com";
        url = "https://matrix.beeper.com";
      };
    };
  };

  heywoodlh.home = {
    defaults = true;
    git.enable = true;
    github-cli = true;
    helix = {
      enable = true;
      ai = true;
    };
    aerc = {
      enable = true;
      accounts = {
        protonmail = {
          source = "imap+insecure://l.spencer.heywood%40protonmail.com@protonmail-bridge.barn-banana.ts.net:143";
          source-cred-cmd = "${aercCred}";
          outgoing = "smtp+insecure://l.spencer.heywood%40protonmail.com@protonmail-bridge.barn-banana.ts.net:25";
          outgoing-cred-cmd = "${aercCred}";
          default = "INBOX";
          copy-to = "Sent";
          from = "Spencer Heywood <spencer@heywoodlh.io>";
          aliases = "Spencer Heywood <*@protonmail.com>,Spencer Heywood <*@pm.me>,LaMar Heywood <wgu@heywoodlh.io>,Spencer Heywood <heywoodlh@heywoodlh.io>";
          signature-file = "${pkgs.writeText "signature.txt" "- L. Spencer Heywood"}";
          address-book-cmd = "${pkgs.khard}/bin/khard email -a personal --parsable --remove-first-line %s";
        };
        wgu = {
          source = "imap+insecure://lheywo3%40wgu.edu@davmail.barn-banana.ts.net:143";
          source-cred-cmd = "${wguCred}";
          outgoing = "smtp+insecure://lheywo3%40wgu.edu@davmail.barn-banana.ts.net:25";
          outgoing-cred-cmd = "${wguCred}";
          default = "INBOX";
          copy-to = "Sent";
          from = "LaMar S. Heywood <lheywo3@wgu.edu>";
          signature-file = "${pkgs.writeText "signature.txt" "- LaMar Heywood"}";
        };
      };
    };
    btop = true;
    syncthing = true;
    search-tui.enable = true;
    skills-mcp.enable = true;
    llm = {
      enable = true;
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
  };
}
