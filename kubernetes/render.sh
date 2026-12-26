#!/usr/bin/env bash

root_dir="$( cd -- "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"

applications=(
  "actual"
  "attic"
  "beeper-bridges"
  "hermes-agent"
  "cloudflared"
  "cert-manager"
  "cleanup"
  "crowdsec"
  "coredns"
  "coredns-kube-system"
  "crossplane"
  "davmail"
  "drawio"
  "duplicati"
  "flan-scan"
  "fleetdm"
  "fuse-device-plugin"
  "ersatztv"
  "grafana"
  "harbor"
  "healthchecks"
  "homepage"
  "home-assistant"
  "homebridge"
  "http-files"
  "immich"
  "immich-machine-learning"
  "intel-gpu-plugin"
  "istio"
  "iperf"
  "juabsd-forwarder"
  "kodus"
  "lancache"
  "limit-ranges"
  "lmstudio"
  "media"
  "memos"
  "metasploit"
  "meshtastic"
  "miniflux"
  "modsync"
  "namespaces"
  "nfcapd"
  "nomad"
  "ntfy"
  "nuclei"
  "opentodo"
  "pinchflat"
  "priority-classes"
  "prometheus"
  "protonmail-bridge"
  "rocketchat"
  "rsshub"
  "rustdesk"
  "rustdesk-web"
  "samplicator"
  "scrutiny-proxy"
  "spindle"
  "silverbullet"
  "syncthing"
  "syslog"
  "tailscale-dns-bridge"
  "tor-socks-proxy"
  "xpipe"
  "yattee-web"
  "yattee"
)

set -e

if [[ -n "${1}" ]]
then
    out="$(nix build --no-link --print-out-paths "${root_dir}#${1}")"
    cat "${out}"
    exit 0
fi

set -x
rm -rf "${root_dir}/manifests"
mkdir -p "${root_dir}/manifests"

installables=()
for app in "${applications[@]}"
do
    installables+=("${root_dir}#${app}")
done

if ! results="$(nix build --no-link --json "${installables[@]}")"
then
    printf "Error rendering manifests, halting execution\n"
    exit 1
fi

for i in "${!applications[@]}"
do
    out="$(jq -r ".[${i}].outputs.out" <<<"${results}")"
    install -m 644 "${out}" "${root_dir}/manifests/${applications[${i}]}.yaml"
done
