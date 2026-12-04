#!/usr/bin/env bash
set -euo pipefail

annotation="heywoodlh.io/cascade-replicas"
max_cpu="${CASCADE_MAX_CPU:-70}"
max_memory="${CASCADE_MAX_MEMORY:-85}"
calm_timeout="${CASCADE_CALM_TIMEOUT:-300}"
metrics_wait="${CASCADE_METRICS_WAIT:-0}"
settle="${CASCADE_SETTLE:-0}"
max_inflight="${CASCADE_MAX_INFLIGHT:-4}"
fail_fast="${CASCADE_FAIL_FAST:-120}"
positional=()
timeout="${CASCADE_TIMEOUT:-10m}"
ready_timeout="${CASCADE_READY_TIMEOUT:-900}"
read -r -a exclude <<<"${CASCADE_EXCLUDE_NAMESPACES-kube-system kube-public kube-node-lease coredns cert-manager istio-system tailscale upbound-system}"
read -r -a dependencies <<<"${CASCADE_DEPENDENCIES-kube-system/deployment/onepassword-connect kube-system/deployment/onepassword-connect-operator tailscale/deployment/operator kube-system/daemonset/intel-gpu-plugin istio-system/deployment/istiod istio-system/deployment/plex-gateway istio-system/deployment/immich-gateway istio-system/deployment/immich-tailscale-gateway}"
read -r -a node_resources <<<"${CASCADE_NODE_RESOURCES-gpu.intel.com/i915}"
dependency_timeout="${CASCADE_DEPENDENCY_TIMEOUT:-600}"
drain_timeout="${CASCADE_DRAIN_TIMEOUT:-240}"
include_prioritized=false
dry_run=false

usage() {
  cat <<EOF
Park workloads at 0 replicas and bring them back one at a time, highest
PriorityClass first, so a k3s restart does not start every pod at once.

Usage: cascade.sh <command> [options]

Commands:
  down   Scale Deployments/StatefulSets to 0, saving replicas in the
         $annotation annotation. Skips excluded namespaces, workloads owned
         by another object, and (unless --all) prioritized workloads that
         are not annotated heywoodlh.io/cascade=always.
  up     Wait for the API, nodes and dependencies, then restore every parked
         workload in priority order. A workload starts as soon as node
         CPU/memory are under the thresholds and fewer than --max-inflight
         restores are still rolling out.
  rollout NAMESPACE KIND/NAME
         Wait for one rollout like kubectl rollout status, but give up early
         when its pods stay in a fatal state (crash loop, image pull or config
         error) for --fail-fast seconds.
  drain  Wait until no pods of parked workloads are left running or
         terminating (down does this automatically).
  deps   Wait for the cluster dependencies (${dependencies[*]})
         and for nodes to advertise ${node_resources[*]}. Missing
         dependencies are skipped; each wait shares one deadline.
  gate   Wait until node CPU and memory are at or below the thresholds.
         Exits 2 if node metrics are unavailable.

Options:
  --all                 down: also park prioritized workloads.
  --dry-run             down/up: print what would change without patching.
  --exclude "NS ..."    Namespaces to leave alone (default: ${exclude[*]}).
  --max-cpu PERCENT     CPU threshold, 0 disables (default: $max_cpu).
  --max-memory PERCENT  Memory threshold, 0 disables (default: $max_memory).
  --calm-timeout SECS   Give up waiting for calm after this long (default: $calm_timeout).
  --metrics-wait SECS   Keep waiting this long for node metrics (default: $metrics_wait).
  --settle SECS         up: pause after starting each workload (default: $settle).
  --max-inflight N      up: workloads allowed to be rolling out at once (default: $max_inflight).
  --fail-fast SECS      up/rollout: fail once pods stay broken this long, 0 disables (default: $fail_fast).
  --timeout DURATION    up: rollout timeout per workload (default: $timeout).
  --drain-timeout SECS  down/drain: how long to wait for parked pods to exit (default: $drain_timeout).
  --dependency-timeout SECS
                        deps: total time to wait for dependencies (default: $dependency_timeout).
EOF
}

cmd="${1:-}"
[[ -n "$cmd" ]] && shift
while [[ $# -gt 0 ]]; do
  case "$1" in
    --all) include_prioritized=true ;;
    --dry-run) dry_run=true ;;
    --exclude) read -r -a exclude <<<"${2?--exclude needs a value}"; shift ;;
    --max-cpu) max_cpu="${2:?--max-cpu needs a value}"; shift ;;
    --max-memory) max_memory="${2:?--max-memory needs a value}"; shift ;;
    --calm-timeout) calm_timeout="${2:?--calm-timeout needs a value}"; shift ;;
    --metrics-wait) metrics_wait="${2:?--metrics-wait needs a value}"; shift ;;
    --settle) settle="${2:?--settle needs a value}"; shift ;;
    --max-inflight) max_inflight="${2:?--max-inflight needs a value}"; shift ;;
    --fail-fast) fail_fast="${2:?--fail-fast needs a value}"; shift ;;
    --timeout) timeout="${2:?--timeout needs a value}"; shift ;;
    --dependency-timeout) dependency_timeout="${2:?--dependency-timeout needs a value}"; shift ;;
    --drain-timeout) drain_timeout="${2:?--drain-timeout needs a value}"; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    *) positional+=("$1") ;;
  esac
  shift
done

patch() {
  if $dry_run; then
    return 0
  fi
  kubectl -n "$1" patch "$2" --type merge -p "$3" >/dev/null
}

log() {
  printf '%s %s\n' "$(date +%H:%M:%S)" "$*"
}

node_usage() {
  kubectl top nodes --no-headers 2>/dev/null |
    awk '{gsub("%", "", $3); gsub("%", "", $5); if ($3 > c) c = $3; if ($5 > m) m = $5}
         END {if (NR) print c + 0, m + 0}'
}

gate() {
  ((max_cpu > 0 || max_memory > 0)) || return 0
  local waited=0 announced=false cpu mem usage
  while :; do
    usage="$(node_usage)"
    if [[ -z "$usage" ]]; then
      if ((waited >= metrics_wait)); then
        log "node metrics unavailable"
        return 2
      fi
    else
      read -r cpu mem <<<"$usage"
      if { ((max_cpu == 0)) || ((cpu <= max_cpu)); } && { ((max_memory == 0)) || ((mem <= max_memory)); }; then
        return 0
      fi
      if ((waited >= calm_timeout)); then
        log "node still at cpu ${cpu}% memory ${mem}% after ${calm_timeout}s; continuing"
        return 0
      fi
      if ! $announced; then
        log "node at cpu ${cpu}% memory ${mem}%, waiting for <= ${max_cpu}%/${max_memory}%"
        announced=true
      fi
    fi
    sleep 5
    waited=$((waited + 5))
  done
}

seconds_of() {
  local value="$1"
  case "$value" in
    *h) echo $((${value%h} * 3600)) ;;
    *m) echo $((${value%m} * 60)) ;;
    *s) echo "${value%s}" ;;
    *) echo "$value" ;;
  esac
}

watch_rollout() {
  local ns="$1" ref="$2" deadline selector reasons broken_since=0
  deadline=$((SECONDS + $(seconds_of "$timeout")))
  selector="$(kubectl -n "$ns" get "$ref" -o json |
    jq -r '.spec.selector.matchLabels // {} | to_entries | map("\(.key)=\(.value)") | join(",")')"
  while :; do
    kubectl -n "$ns" rollout status "$ref" --timeout=10s >/dev/null 2>&1 && return 0
    if ((SECONDS >= deadline)); then
      log "$ref -n $ns not ready after $timeout"
      return 1
    fi
    ((fail_fast > 0)) && [[ -n "$selector" ]] || continue
    reasons="$(kubectl -n "$ns" get pods -l "$selector" -o json | jq -r '
      [.items[].status | ((.initContainerStatuses // []) + (.containerStatuses // []))[]
        | .state.waiting.reason // empty
        | select(IN("CrashLoopBackOff", "ImagePullBackOff", "ErrImagePull",
            "CreateContainerConfigError", "CreateContainerError", "InvalidImageName"))]
      | unique | join(",")')"
    if [[ -z "$reasons" ]]; then
      broken_since=0
    elif ((broken_since == 0)); then
      broken_since=$SECONDS
    elif ((SECONDS - broken_since >= fail_fast)); then
      log "$ref -n $ns stuck in $reasons for ${fail_fast}s; giving up"
      return 1
    fi
  done
}

wait_for_cluster() {
  local waited=0
  until kubectl get --raw /readyz >/dev/null 2>&1; do
    if ((waited >= ready_timeout)); then
      log "API server not ready after ${ready_timeout}s"
      return 1
    fi
    sleep 5
    waited=$((waited + 5))
  done
  kubectl wait --for=condition=Ready nodes --all --timeout="${ready_timeout}s" >/dev/null
}

deps() {
  local deadline=$((SECONDS + dependency_timeout)) dep ns kind name left resource have
  for dep in "${dependencies[@]}"; do
    IFS=/ read -r ns kind name <<<"$dep"
    if ! kubectl -n "$ns" get "$kind/$name" >/dev/null 2>&1; then
      log "dependency $dep not found; skipping"
      continue
    fi
    left=$((deadline - SECONDS))
    ((left < 1)) && left=1
    if kubectl -n "$ns" rollout status "$kind/$name" --timeout="${left}s" >/dev/null 2>&1; then
      log "dependency $dep ready"
    else
      log "dependency $dep not ready; continuing anyway"
    fi
  done
  for resource in "${node_resources[@]}"; do
    while :; do
      have="$(kubectl get nodes -o json |
        jq -r --arg r "$resource" '[.items[].status.allocatable[$r] // "0" | tonumber] | max // 0')"
      if ((have > 0)); then
        log "nodes advertise $resource"
        break
      fi
      if ((SECONDS >= deadline)); then
        log "no node advertises $resource; continuing anyway"
        break
      fi
      sleep 5
    done
  done
}

excluded_json() {
  printf '%s\n' "${exclude[@]}" | jq -R . | jq -sc .
}

down() {
  local parked=0 kind ns name replicas saved
  while IFS='|' read -r kind ns name replicas saved; do
    if [[ -n "$saved" ]]; then
      patch "$ns" "$kind/$name" '{"spec":{"replicas":0}}'
    else
      patch "$ns" "$kind/$name" "{\"metadata\":{\"annotations\":{\"$annotation\":\"$replicas\"}},\"spec\":{\"replicas\":0}}"
    fi
    log "$($dry_run && echo "would park" || echo parked) $kind/$name -n $ns (${saved:-$replicas} replicas)"
    parked=$((parked + 1))
  done < <(
    kubectl get deployments,statefulsets -A -o json |
      jq -r --argjson exclude "$(excluded_json)" --arg key "$annotation" --argjson all "$include_prioritized" '
        .items[]
        | select((.metadata.namespace as $ns | $exclude | index($ns)) | not)
        | select((.metadata.ownerReferences // []) | length == 0)
        | select($all
            or (.spec.template.spec.priorityClassName // "") == ""
            or .metadata.annotations["heywoodlh.io/cascade"] == "always")
        | (.metadata.annotations[$key] // "") as $saved
        | select((.spec.replicas // 1) > 0)
        | "\(.kind)|\(.metadata.namespace)|\(.metadata.name)|\(.spec.replicas // 1)|\($saved)"'
  )
  log "$($dry_run && echo "would park" || echo parked) $parked workloads"
  $dry_run || drain
}

parked_pods() {
  local selectors
  selectors="$(kubectl get deployments,statefulsets -A -o json |
    jq -c --arg key "$annotation" '[.items[]
      | select(.metadata.annotations[$key] != null and (.spec.replicas // 1) == 0)
      | select((.spec.selector.matchLabels // {}) != {})
      | {ns: .metadata.namespace, labels: .spec.selector.matchLabels}]')"
  kubectl get pods -A -o json |
    jq --argjson sel "$selectors" '[.items[]
      | select(.status.phase != "Succeeded" and .status.phase != "Failed")
      | . as $p
      | select(any($sel[]; .ns == $p.metadata.namespace
          and (.labels | to_entries | all(.value == ($p.metadata.labels // {})[.key]))))]
      | length'
}

drain() {
  local deadline=$((SECONDS + drain_timeout)) left announced=false
  while :; do
    left="$(parked_pods)"
    if ((left == 0)); then
      log "all parked pods have exited"
      return 0
    fi
    if ((SECONDS >= deadline)); then
      log "$left parked pods still running after ${drain_timeout}s; continuing"
      return 0
    fi
    if ! $announced; then
      log "waiting for $left parked pods to exit"
      announced=true
    fi
    sleep 5
  done
}

up() {
  wait_for_cluster
  $dry_run || deps
  local values kind ns name replicas restored=0 failed=0 rc
  local -A inflight=()
  values="$(kubectl get priorityclasses -o json | jq -c '[.items[] | {(.metadata.name): .value}] | add // {}')"
  reap() {
    local pid status=0
    wait -n -p pid "${!inflight[@]}" || status=$?
    if ((status == 0)); then
      log "${inflight[$pid]} is ready"
      restored=$((restored + 1))
    else
      log "${inflight[$pid]} did not become ready"
      failed=$((failed + 1))
    fi
    unset "inflight[$pid]"
  }
  while IFS='|' read -r _ kind ns name replicas; do
    if $dry_run; then
      log "would restore $kind/$name -n $ns to $replicas"
      continue
    fi
    while ((${#inflight[@]} >= max_inflight)); do
      reap
    done
    rc=0
    gate || rc=$?
    ((rc == 2)) && max_cpu=0 && max_memory=0
    patch "$ns" "$kind/$name" "{\"metadata\":{\"annotations\":{\"$annotation\":null}},\"spec\":{\"replicas\":$replicas}}"
    log "restoring $kind/$name -n $ns to $replicas (${#inflight[@]} others rolling out)"
    watch_rollout "$ns" "$kind/$name" &
    inflight[$!]="$kind/$name -n $ns"
    ((settle > 0)) && sleep "$settle"
  done < <(
    kubectl get deployments,statefulsets -A -o json |
      jq -r --arg key "$annotation" --argjson values "$values" '
        .items[]
        | select(.metadata.annotations[$key] != null)
        | ($values[.spec.template.spec.priorityClassName // ""] // 0) as $p
        | "\($p)|\(.kind)|\(.metadata.namespace)|\(.metadata.name)|\(.metadata.annotations[$key])"' |
      sort -t'|' -k1,1nr -k3,3 -k4,4
  )
  while ((${#inflight[@]})); do
    reap
  done
  log "restored $restored workloads, $failed not ready"
}

case "$cmd" in
  down) down ;;
  up) up ;;
  gate) gate ;;
  deps) deps ;;
  drain) drain ;;
  rollout)
    ((${#positional[@]} == 2)) || { echo "usage: cascade.sh rollout NAMESPACE KIND/NAME" >&2; exit 2; }
    watch_rollout "${positional[0]}" "${positional[1]}"
    ;;
  -h|--help|"") usage ;;
  *) echo "unknown command: $cmd" >&2; usage >&2; exit 2 ;;
esac
