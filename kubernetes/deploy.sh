#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd -- "$(dirname "$0")" >/dev/null 2>&1; pwd -P)"

assume_yes=false
dry_run=false
do_delete=true
do_render=true
continue_on_error=false
timeout="10m"
from_app=""
only=()
list_only=false

usage() {
  cat <<'EOF'
Render manifests, prune retired workloads, then apply in CI order one phase at
a time, waiting for every Deployment/StatefulSet/DaemonSet to roll out before
moving on.

Usage: ./deploy.sh [options]

  -y, --yes              Skip the deletion confirmation prompt.
      --dry-run          Render and show the plan without changing the cluster.
      --no-delete        Keep the retired workloads (skip the prune phase).
      --no-render        Skip ./render.sh (reuse the manifests already on disk).
      --continue-on-error
                         Keep going when a workload fails to roll out.
      --timeout DURATION Rollout timeout per workload (default: 10m).
      --from APP         Start at APP in the apply order (resume a failed run).
      --only APP[,APP]   Apply only these apps (repeatable or comma-separated).
      --list             Print the apply order and exit.
  -h, --help             Show this help.

Phases, in order:
  1. render  ./render.sh (all apps)
  2. prune   delete the Deployments/Services/rolebindings removed by #221/#227/#229
  3. apply   priority-classes, limit-ranges, namespaces first, then every other
             manifest alphabetically (the same order as kubernetes-cd.yaml),
             waiting for each workload's rollout before the next file.

On a brand-new cluster apply istio first, then the rest:
  ./deploy.sh --only istio -y && ./deploy.sh --from android -y
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes) assume_yes=true ;;
    --dry-run) dry_run=true ;;
    --no-delete) do_delete=false ;;
    --no-render) do_render=false ;;
    --continue-on-error) continue_on_error=true ;;
    --timeout) timeout="${2:?--timeout needs a value}"; shift ;;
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
    echo "not a TTY: re-run with -y to confirm deletions" >&2
    return 1
  fi
  local answer
  read -r -p "$1 [y/N] " answer
  [[ "$answer" == y || "$answer" == Y ]]
}

preflight() {
  kubectl get namespaces >/dev/null 2>&1 || {
    echo "cannot reach the cluster (check KUBECONFIG)" >&2
    exit 1
  }
}

bootstrap=(priority-classes limit-ranges namespaces)

file_for() {
  printf '%s/manifests/%s.yaml\n' "$root_dir" "$1"
}

# Same order the CD workflow uses: alphabetical over manifests/*.yaml, with the
# cluster-scoped bootstrap objects first so priorityClassName/LimitRange
# defaulting is in place before any workload is created.
mapfile -t apps < <(
  sed -n '/^applications=(/,/^)/p' "$root_dir/render.sh" |
    grep -oP '^\s+"\K[^"]+' | sort
)
if ((${#apps[@]} == 0)); then
  echo "could not read the application list from render.sh" >&2
  exit 1
fi
ordered=("${bootstrap[@]}")
for app in "${apps[@]}"; do
  skip=false
  for name in "${bootstrap[@]}"; do
    [[ "$app" == "$name" ]] && skip=true
  done
  $skip || ordered+=("$app")
done

if $list_only; then
  printf '%s\n' "${ordered[@]}"
  exit 0
fi

preflight

# --- 1. render ------------------------------------------------------------
if $do_render; then
  echo "==> render"
  (cd "$root_dir" && ./render.sh)
else
  echo "==> render (skipped)"
fi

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
)
stale_rbac=(admin cert-manager cloudflared default media monitoring)

if $do_delete; then
  echo "==> prune"
  for entry in "${retired[@]}"; do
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
  for entry in "${retired[@]}"; do
    read -r ns res <<<"$entry"
    run kubectl -n "$ns" delete "$res" --ignore-not-found --wait=false
  done
  for ns in "${stale_rbac[@]}"; do
    run kubectl -n "$ns" delete rolebinding cleanup --ignore-not-found
  done
fi

# --- 3. apply -------------------------------------------------------------
selected=()
started=false
for app in "${ordered[@]}"; do
  if [[ -n "$from_app" ]] && ! $started; then
    [[ "$app" == "$from_app" ]] && started=true || continue
  fi
  if ((${#only[@]})); then
    match=false
    for wanted in "${only[@]}"; do
      [[ "$app" == "$wanted" ]] && match=true
    done
    $match || continue
  fi
  selected+=("$app")
done

if ((${#selected[@]} == 0)); then
  echo "nothing to apply (check --from/--only)" >&2
  exit 1
fi

# Namespaces first, from every manifest that declares one: LimitRanges and
# workloads are namespace-scoped, and some namespaces (kubevirt, harbor,
# kodus, ...) are declared by their own app template rather than
# namespaces.yaml.
if ! $dry_run; then
  echo "==> namespaces"
  while IFS= read -r path; do
    kubectl create --dry-run=client -f "$path" -o json 2>/dev/null |
      jq -c 'select(.kind == "Namespace")' |
      while IFS= read -r doc; do
        printf '%s' "$doc" | kubectl apply -f - >/dev/null
      done || true
  done < <(grep -l '^kind: Namespace' "$root_dir"/manifests/*.yaml)
fi

echo "==> apply (${#selected[@]} apps, rollout timeout $timeout)"
failed=()

for app in "${selected[@]}"; do
  file="$(file_for "$app")"
  [[ -f "$file" ]] || { echo "missing manifest: $file" >&2; exit 1; }

  echo "--> $app"
  if ! run kubectl apply -f "$file"; then
    failed+=("$app (apply)")
    if $continue_on_error; then continue; else break; fi
  fi

  mapfile -t workloads < <(
    kubectl create --dry-run=client -f "$file" -o json 2>/dev/null |
      jq -r 'select(.kind == "Deployment" or .kind == "StatefulSet" or .kind == "DaemonSet") |
             "\(.kind)|\(.metadata.namespace)|\(.metadata.name)"'
  )

  for workload in "${workloads[@]}"; do
    IFS='|' read -r kind ns name <<<"$workload"
    echo "      wait $kind/$name -n $ns"
    if $dry_run; then
      continue
    fi
    if ! kubectl -n "$ns" rollout status "$kind/$name" --timeout="$timeout"; then
      failed+=("$app ($kind/$name)")
      echo "!!! $kind/$name in $ns did not become ready" >&2
      kubectl -n "$ns" get pods -o wide >&2 || true
      if $continue_on_error; then continue; else break 2; fi
    fi
  done
done

if ((${#failed[@]})); then
  echo "==> failed: ${failed[*]}" >&2
  echo "resume with: $0 --from <app> $*" >&2
  exit 1
fi

echo "==> done: ${#selected[@]} apps applied"
