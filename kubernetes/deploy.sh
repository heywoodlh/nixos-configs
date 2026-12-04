#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd -- "$(dirname "$0")" >/dev/null 2>&1; pwd -P)"
orig_args=("$@")

assume_yes=false
dry_run=false
do_delete=true
do_render=true
continue_on_error=false
cold=false
restart=false
timeout="10m"
settle=0
max_inflight=4
fail_fast=120
use_proxy=true
max_cpu=70
max_memory=85
calm_timeout=300
from_app=""
only=()
list_only=false
annotation="heywoodlh.io/cascade-replicas"

usage() {
  cat <<'EOF'
Render manifests, prune retired workloads, then roll the cluster out in
tiers: each app starts once node CPU/memory are under the thresholds and
fewer than --max-inflight rollouts are still in progress.

Usage: ./deploy.sh [options]

  -y, --yes              Skip confirmation prompts.
      --dry-run          Render and show the plan without changing the cluster.
      --cold             Scale every non-infra Deployment/StatefulSet to 0
                         first, then bring them back tier by tier. Use this to
                         recover from a restart storm or a stuck cluster.
      --restart          Rollout-restart workloads whose spec did not change,
                         so every pod is cycled in cascade order.
      --no-delete        Skip the prune phase.
      --no-render        Skip ./render.sh (reuse the manifests already on disk).
      --continue-on-error
                         Keep going when a workload fails to roll out.
      --timeout DURATION Rollout timeout per workload (default: 10m).
      --settle SECONDS   Pause after starting each app (default: 0).
      --max-inflight N   Workloads allowed to be rolling out at once
                         (default: 4, 1 waits for each app in turn).
      --fail-fast SECONDS
                         Fail a rollout once its pods stay in a crash loop or
                         image/config error this long (default: 120, 0 disables).
      --no-proxy         Call the API with your kubeconfig directly instead of
                         through a kubectl proxy that authenticates once.
      --max-cpu PERCENT  Before each app, wait until node CPU is at or below
                         PERCENT (default: 70, 0 disables). Needs metrics-server.
      --max-memory PERCENT
                         Same for node memory (default: 85, 0 disables).
      --calm-timeout SECONDS
                         Give up waiting for calm after this long (default: 300).
      --from APP         Start at APP in the cascade order (resume a failed run).
      --only APP[,APP]   Apply only these apps (repeatable or comma-separated).
      --list             Print the cascade order and exit (reads manifests/).
  -h, --help             Show this help.

Phases, in order:
  1. render     ./render.sh (all apps)
  2. prune      retired workloads, stale rolebindings, and Jobs whose pods
                are stuck Pending (they would all start at once otherwise)
  3. bootstrap  priority-classes, every Namespace, limit-ranges, namespaces
  4. quiesce    (--cold only) scale workloads to 0 and wait for their pods
                to exit (cascade.sh drain), saving replicas in the
                heywoodlh.io/cascade-replicas annotation (shared with
                cascade.sh, which k3s-cascade.service runs on the node)
  5. cascade    infra -> dependencies (cascade.sh deps: 1Password, Tailscale
                operator, GPU plugin, Istio) -> prioritized apps (highest
                PriorityClass first) -> everything else alphabetically
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes) assume_yes=true ;;
    --dry-run) dry_run=true ;;
    --cold) cold=true ;;
    --restart) restart=true ;;
    --no-delete) do_delete=false ;;
    --no-render) do_render=false ;;
    --continue-on-error) continue_on_error=true ;;
    --timeout) timeout="${2:?--timeout needs a value}"; shift ;;
    --settle) settle="${2:?--settle needs a value}"; shift ;;
    --max-inflight) max_inflight="${2:?--max-inflight needs a value}"; shift ;;
    --fail-fast) fail_fast="${2:?--fail-fast needs a value}"; shift ;;
    --no-proxy) use_proxy=false ;;
    --max-cpu) max_cpu="${2:?--max-cpu needs a value}"; shift ;;
    --max-memory) max_memory="${2:?--max-memory needs a value}"; shift ;;
    --calm-timeout) calm_timeout="${2:?--calm-timeout needs a value}"; shift ;;
    --from) from_app="${2:?--from needs an app}"; shift ;;
    --only)
      IFS=',' read -r -a _parts <<<"${2:?--only needs an app}"
      only+=("${_parts[@]}")
      shift
      ;;
    --list) list_only=true ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

command -v kubectl >/dev/null 2>&1 || { echo "kubectl not found" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq not found" >&2; exit 1; }

run() {
  if $dry_run; then
    printf '  [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

confirm() {
  $assume_yes && return 0
  if [[ ! -t 0 ]]; then
    echo "not a TTY: re-run with -y to confirm" >&2
    return 1
  fi
  local answer
  read -r -p "$1 [y/N] " answer
  [[ "$answer" == y || "$answer" == Y ]]
}

file_for() {
  printf '%s/manifests/%s.yaml\n' "$root_dir" "$1"
}

in_list() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

bootstrap=(priority-classes limit-ranges namespaces)
infra=(
  coredns-kube-system
  coredns
  cert-manager
  fuse-device-plugin
  intel-device-plugin
  intel-gpu-plugin
  metrics-server
  istio
  crossplane
)

mapfile -t apps < <(
  sed -n '/^applications=(/,/^)/p' "$root_dir/render.sh" |
    grep -oP '^\s+"\K[^"]+' | sort
)
if ((${#apps[@]} == 0)); then
  echo "could not read the application list from render.sh" >&2
  exit 1
fi

declare -A class_value=()
while read -r name value; do
  class_value["$name"]="$value"
done < <(
  awk '/^kind: PriorityClass/ {pc=1} /^---/ {pc=0; name=""}
       pc && /^  name:/ {name=$2}
       pc && /^value:/ && name != "" {print name, $2}' \
    "$root_dir/templates/priority-classes.yaml"
)

app_priority() {
  local file best=0 class
  file="$(file_for "$1")"
  [[ -f "$file" ]] || { echo 0; return; }
  while read -r class; do
    local value="${class_value[$class]:-0}"
    ((value > best)) && best="$value"
  done < <(grep -oP '^\s*priorityClassName:\s*"?\K[^"\s]+' "$file" || true)
  echo "$best"
}

ordered=("${bootstrap[@]}")
for app in "${infra[@]}"; do
  in_list "$app" "${apps[@]}" && ordered+=("$app")
done
prioritized=()
rest=()
while read -r _ app; do
  prioritized+=("$app")
done < <(
  for app in "${apps[@]}"; do
    in_list "$app" "${bootstrap[@]}" "${infra[@]}" && continue
    p="$(app_priority "$app")"
    ((p > 0)) && printf '%s %s\n' "$p" "$app"
  done | sort -k1,1nr -k2,2
)
for app in "${apps[@]}"; do
  in_list "$app" "${bootstrap[@]}" "${infra[@]}" "${prioritized[@]}" || rest+=("$app")
done
ordered+=("${prioritized[@]}" "${rest[@]}")

tier_of() {
  if in_list "$1" "${bootstrap[@]}"; then echo bootstrap
  elif in_list "$1" "${infra[@]}"; then echo infra
  elif ((${#prioritized[@]})) && in_list "$1" "${prioritized[@]}"; then echo priority
  else echo rest
  fi
}

if $list_only; then
  for app in "${ordered[@]}"; do
    printf '%s\t%s\n' "$(tier_of "$app")" "$app"
  done
  exit 0
fi

work_dir="$(mktemp -d)"
proxy_pid=""
cleanup() {
  local pids
  mapfile -t pids < <(jobs -pr)
  ((${#pids[@]})) && kill "${pids[@]}" 2>/dev/null
  rm -rf "$work_dir"
}
trap cleanup EXIT

start_proxy() {
  local port=""
  kubectl proxy --port=0 --address=127.0.0.1 >"$work_dir/proxy.log" 2>&1 &
  proxy_pid=$!
  for _ in $(seq 1 300); do
    port="$(grep -oP 'Starting to serve on 127\.0\.0\.1:\K[0-9]+' "$work_dir/proxy.log" || true)"
    [[ -n "$port" ]] && break
    kill -0 "$proxy_pid" 2>/dev/null || break
    sleep 0.1
  done
  if [[ -z "$port" ]]; then
    echo "kubectl proxy did not start:" >&2
    cat "$work_dir/proxy.log" >&2
    exit 1
  fi
  cat >"$work_dir/kubeconfig" <<KUBECONFIG
apiVersion: v1
kind: Config
clusters:
  - name: proxy
    cluster:
      server: http://127.0.0.1:$port
users:
  - name: proxy
    user: {}
contexts:
  - name: proxy
    context:
      cluster: proxy
      user: proxy
current-context: proxy
KUBECONFIG
  export KUBECONFIG="$work_dir/kubeconfig"
}

$use_proxy && start_proxy

kubectl get namespaces >/dev/null 2>&1 || {
  echo "cannot reach the cluster (check KUBECONFIG)" >&2
  exit 1
}

selected=()
started=false
for app in "${ordered[@]}"; do
  if [[ -n "$from_app" ]] && ! $started; then
    if [[ "$app" != "$from_app" ]]; then continue; fi
    started=true
  fi
  if ((${#only[@]})) && ! in_list "$app" "${only[@]}"; then
    continue
  fi
  selected+=("$app")
done
if ((${#selected[@]} == 0)); then
  echo "nothing to apply (check --from/--only)" >&2
  exit 1
fi

# --- 1. render ------------------------------------------------------------
if $do_render; then
  echo "==> render"
  (cd "$root_dir" && ./render.sh)
else
  echo "==> render (skipped)"
fi

workloads_in() {
  kubectl create --dry-run=client -f "$1" -o json 2>/dev/null |
    jq -r 'if .kind == "List" then .items[] else . end |
           select(.kind == "Deployment" or .kind == "StatefulSet" or .kind == "DaemonSet") |
           "\(.kind)|\(.metadata.namespace // "default")|\(.metadata.name)|\(.spec.replicas // "")"'
}

declare -A app_workloads=()
for app in "${selected[@]}"; do
  file="$(file_for "$app")"
  [[ -f "$file" ]] && app_workloads["$app"]="$(workloads_in "$file")"
done

workloads_of() {
  [[ -n "${app_workloads[$1]:-}" ]] && printf '%s\n' "${app_workloads[$1]}"
  return 0
}

# --- 2. prune -------------------------------------------------------------
retired=(
  "gaming deployment/redm"
  "gaming deployment/skyrim-together"
  "gaming deployment/minecraft-bedrock"
  "gaming deployment/minecraft-java"
  "gaming deployment/palworld"
  "default deployment/gods-eye-view"
  "open-webui deployment/open-webui-deployment"
  "open-webui service/open-webui"
  "tailscale limitrange/defaults"
)
stale_rbac=(admin cert-manager cloudflared default media monitoring)

if $do_delete; then
  echo "==> prune"
  mapfile -t stuck_jobs < <(
    kubectl get pods -A --field-selector=status.phase=Pending -o json |
      jq -r '.items[] | .metadata.namespace as $ns |
             .metadata.ownerReferences[]? | select(.kind == "Job") | "\($ns) job/\(.name)"' |
      sort -u
  )
  for entry in "${retired[@]}" "${stuck_jobs[@]}"; do
    read -r ns res <<<"$entry"
    printf '  %s/%s\n' "$ns" "$res"
  done
  for ns in "${stale_rbac[@]}"; do
    printf '  %s/rolebinding/cleanup\n' "$ns"
  done
  if ! $dry_run && ! confirm "Delete the resources above?"; then
    echo "aborted" >&2
    exit 1
  fi
  for entry in "${retired[@]}" "${stuck_jobs[@]}"; do
    read -r ns res <<<"$entry"
    run kubectl -n "$ns" delete "$res" --ignore-not-found --wait=false
  done
  for ns in "${stale_rbac[@]}"; do
    run kubectl -n "$ns" delete rolebinding cleanup --ignore-not-found
  done
fi

# --- 3. bootstrap ---------------------------------------------------------
echo "==> bootstrap"
if ! $dry_run; then
  kubectl apply -f "$(file_for priority-classes)" >/dev/null
  while IFS= read -r path; do
    kubectl create --dry-run=client -f "$path" -o json 2>/dev/null |
      jq -c 'if .kind == "List" then .items[] else . end | select(.kind == "Namespace")' |
      while IFS= read -r doc; do
        printf '%s' "$doc" | kubectl apply -f - >/dev/null
      done || true
  done < <(grep -l '^kind: Namespace' "$root_dir"/manifests/*.yaml)
fi

live_state() {
  kubectl -n "$2" get "$1/$3" -o json 2>/dev/null |
    jq -r --arg key "$annotation" '"\(.spec.replicas // "")|\(.metadata.annotations[$key] // "")|\(.metadata.generation)"' || true
}

# --- 4. quiesce -----------------------------------------------------------
if $cold; then
  echo "==> quiesce"
  declare -A live_replicas=() live_saved=()
  while IFS='|' read -r kind ns name replicas saved; do
    live_replicas["$kind|$ns|$name"]="$replicas"
    live_saved["$kind|$ns|$name"]="$saved"
  done < <(
    kubectl get deployments,statefulsets -A -o json |
      jq -r --arg key "$annotation" '.items[] |
        "\(.kind)|\(.metadata.namespace)|\(.metadata.name)|\(.spec.replicas // 1)|\(.metadata.annotations[$key] // "")"'
  )
  targets=()
  for app in "${selected[@]}"; do
    case "$(tier_of "$app")" in bootstrap|infra) continue ;; esac
    while IFS='|' read -r kind ns name _; do
      [[ "$kind" == DaemonSet ]] && continue
      live="${live_replicas["$kind|$ns|$name"]:-}"
      [[ -z "$live" || "$live" == 0 ]] && continue
      targets+=("$kind|$ns|$name|$live|${live_saved["$kind|$ns|$name"]:-}")
      printf '  %s/%s -n %s (%s -> 0)\n' "$kind" "$name" "$ns" "$live"
    done < <(workloads_of "$app")
  done
  if ((${#targets[@]})); then
    if ! $dry_run && ! confirm "Scale the workloads above to 0?"; then
      echo "aborted" >&2
      exit 1
    fi
    for target in "${targets[@]}"; do
      IFS='|' read -r kind ns name live saved <<<"$target"
      run kubectl -n "$ns" patch "$kind/$name" --type merge \
        -p "{\"metadata\":{\"annotations\":{\"$annotation\":\"${saved:-$live}\"}},\"spec\":{\"replicas\":0}}" >/dev/null
    done
    $dry_run || "$root_dir/cascade.sh" drain | sed 's/^/  /'
  fi
fi

gate_disabled=false
wait_for_calm() {
  $gate_disabled && return 0
  local rc=0
  "$root_dir/cascade.sh" gate --max-cpu "$max_cpu" --max-memory "$max_memory" \
    --calm-timeout "$calm_timeout" | sed 's/^/      /' || rc=$?
  if ((rc == 2)); then
    echo "      node metrics unavailable; gate disabled" >&2
    gate_disabled=true
  fi
}

# --- 5. cascade -----------------------------------------------------------
echo "==> apply (${#selected[@]} apps, up to $max_inflight rollouts at once, timeout $timeout)"
failed=()
deps_checked=false
stop=false
declare -A inflight=()

reap() {
  local pid status=0 app kind ns name
  wait -n -p pid "${!inflight[@]}" || status=$?
  IFS='|' read -r app kind ns name <<<"${inflight[$pid]}"
  unset "inflight[$pid]"
  if ((status == 0)); then
    echo "      ready $kind/$name -n $ns"
    return 0
  fi
  failed+=("$app ($kind/$name)")
  echo "!!! $kind/$name in $ns did not become ready" >&2
  kubectl -n "$ns" get pods -o wide >&2 || true
  $continue_on_error || stop=true
}

reap_all() {
  while ((${#inflight[@]})); do
    reap
  done
}

slot() {
  while ((${#inflight[@]} >= max_inflight)); do
    reap
  done
  $stop && return 1
  wait_for_calm
}

for app in "${selected[@]}"; do
  $stop && break
  file="$(file_for "$app")"
  [[ -f "$file" ]] || { echo "missing manifest: $file" >&2; exit 1; }
  tier="$(tier_of "$app")"

  if ! $deps_checked && [[ "$tier" == priority || "$tier" == rest ]]; then
    reap_all
    $stop && break
    deps_checked=true
    echo "==> dependencies"
    $dry_run || "$root_dir/cascade.sh" deps | sed 's/^/      /'
  fi

  echo "--> [$tier] $app"
  mapfile -t workloads < <(workloads_of "$app")
  if ((${#workloads[@]})) && ! $dry_run; then
    slot || break
  fi

  declare -A before=()
  if $restart; then
    for workload in "${workloads[@]}"; do
      IFS='|' read -r kind ns name _ <<<"$workload"
      before["$workload"]="$(live_state "$kind" "$ns" "$name" | cut -d'|' -f3)"
    done
  fi

  if ! run kubectl apply -f "$file"; then
    failed+=("$app (apply)")
    $continue_on_error || stop=true
    continue
  fi

  for workload in "${workloads[@]}"; do
    IFS='|' read -r kind ns name want <<<"$workload"
    if $dry_run; then
      echo "      start $kind/$name -n $ns"
      continue
    fi

    IFS='|' read -r live saved generation <<<"$(live_state "$kind" "$ns" "$name")"
    if [[ "$kind" != DaemonSet ]]; then
      [[ -z "$want" ]] && want="$saved"
      changes=()
      if [[ -n "$want" && "$live" != "$want" ]]; then
        slot || break 2
        changes+=("\"spec\":{\"replicas\":$want}")
      fi
      [[ -n "$saved" ]] && changes+=("\"metadata\":{\"annotations\":{\"$annotation\":null}}")
      if ((${#changes[@]})); then
        patch="$(IFS=,; echo "{${changes[*]}}")"
        kubectl -n "$ns" patch "$kind/$name" --type merge -p "$patch" >/dev/null
      fi
    fi

    if $restart && [[ -n "${before[$workload]:-}" && "${before[$workload]:-}" == "$generation" ]]; then
      kubectl -n "$ns" rollout restart "$kind/$name" >/dev/null
    fi

    echo "      start $kind/$name -n $ns (${#inflight[@]} others rolling out)"
    "$root_dir/cascade.sh" rollout "$ns" "$kind/$name" --timeout "$timeout" --fail-fast "$fail_fast" \
      > >(sed 's/^[0-9:]* /      /') 2>&1 &
    inflight[$!]="$app|$kind|$ns|$name"
  done
  unset before

  ((${#workloads[@]})) && ! $dry_run && ((settle > 0)) && sleep "$settle"
done

reap_all

if ((${#failed[@]})); then
  echo "==> failed: ${failed[*]}" >&2
  echo "resume with: $0 ${orig_args[*]} --from <app>" >&2
  echo "parked workloads keep their replicas in the $annotation annotation" >&2
  exit 1
fi

echo "==> done: ${#selected[@]} apps applied"
