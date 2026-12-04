import assert from "node:assert/strict";
import { readFileSync, statSync } from "node:fs";
import { resolve } from "node:path";
import { execFileSync } from "node:child_process";

const kubeDir = resolve(import.meta.dirname, "..");
const rootDir = resolve(kubeDir, "..");
const scriptPath = resolve(kubeDir, "cascade.sh");
const script = readFileSync(scriptPath, "utf8");
const deploy = readFileSync(resolve(kubeDir, "deploy.sh"), "utf8");
const module = readFileSync(resolve(rootDir, "nixos/modules/k3s.nix"), "utf8");
const host = readFileSync(resolve(rootDir, "nixos/hosts/homelab.nix"), "utf8");

assert.ok(statSync(scriptPath).mode & 0o111, "cascade.sh must be executable");
assert.match(script, /set -euo pipefail/);

const annotation = 'annotation="heywoodlh.io/cascade-replicas"';
assert.ok(script.includes(annotation), "cascade.sh parks replicas in the shared annotation");
assert.ok(deploy.includes(annotation), "deploy.sh uses the same annotation as cascade.sh");
assert.doesNotMatch(deploy, /state_file/, "deploy.sh keeps no local replica state");
assert.match(deploy, /"\$root_dir\/cascade\.sh" gate/, "deploy.sh reuses the cascade gate");

assert.match(script, /select\(\(\.metadata\.ownerReferences \/\/ \[\]\) \| length == 0\)/, "operator-owned workloads are never parked");
assert.match(script, /select\(\$all\s+or \(\.spec\.template\.spec\.priorityClassName \/\/ ""\) == ""/, "prioritized workloads stay up by default");
assert.match(script, /sort -t'\|' -k1,1nr/, "restores go highest PriorityClass first");
assert.match(script, /kubectl top nodes/);

const help = execFileSync(scriptPath, ["--help"], { encoding: "utf8" });
for (const word of ["down", "up", "gate", "--dry-run", "--max-memory"]) {
  assert.ok(help.includes(word), `cascade.sh --help must mention ${word}`);
}

assert.match(module, /builtins\.readFile \.\.\/\.\.\/kubernetes\/cascade\.sh/);
assert.match(module, /partOf = \["k3s\.service"\]/);
assert.match(module, /wantedBy = \["multi-user\.target" "k3s\.service"\]/);
assert.match(module, /restartIfChanged = false/);
assert.match(module, /ExecStop = "-\$\{cascadeStop\}";/);
assert.match(module, /type = lib\.types\.enum \["shutdown" "always" "never"\];\n\s+default = "shutdown";/, "parking defaults to shutdowns only");
for (const target of ["shutdown.target", "reboot.target", "poweroff.target", "halt.target", "kexec.target"]) {
  assert.ok(module.includes(target), `the stop hook parks on ${target}`);
}
assert.match(readFileSync(resolve(rootDir, "flake.nix"), "utf8"), /\.\/nixos\/modules\/k3s\.nix/);
assert.match(host, /heywoodlh\.nixos\.k3s = \{\n\s+enable = true;/);
assert.match(host, /cascade = \{\n\s+enable = true;/);
assert.doesNotMatch(host, /k3s-server\.nix/);

assert.match(module, /InhibitDelayMaxSec = shutdownGraceTotal \+ 10;/, "logind waits for every shutdown grace period");
assert.match(host, /shutdownGracePeriodByPodPriority = \[/);
assert.match(host, /maxParallelImagePulls = 3;/);
for (const literal of ["onepassword", "istio", "gpu.intel.com", "tailscale0", "192.168.1.22", "users.heywoodlh", "chown -R heywoodlh"]) {
  assert.ok(!module.includes(literal), `cluster-specific value ${literal} belongs in the host file`);
}

assert.match(script, /\.metadata\.annotations\["heywoodlh\.io\/cascade"\] == "always"/, "cascade=always workloads are parked too");
assert.match(script, /\$dry_run \|\| deps/, "up waits for dependencies before restoring");
for (const dep of [
  "kube-system/deployment/onepassword-connect",
  "kube-system/deployment/onepassword-connect-operator",
  "tailscale/deployment/operator",
  "kube-system/daemonset/intel-gpu-plugin",
  "istio-system/deployment/istiod",
  "istio-system/deployment/plex-gateway",
  "istio-system/deployment/immich-gateway",
]) {
  assert.ok(script.includes(dep), `cascade.sh waits for ${dep}`);
  const [ns, kind, name] = dep.split("/");
  const entry = kind === "deployment"
    ? new RegExp(`namespace = "${ns}";\\n\\s+name = "${name}";`)
    : new RegExp(`namespace = "${ns}";\\n\\s+kind = "${kind}";\\n\\s+name = "${name}";`);
  assert.match(host, entry, `homelab cascade waits for ${dep}`);
}
assert.match(script, /gpu\.intel\.com\/i915/);
assert.match(deploy, /"\$root_dir\/cascade\.sh" deps/, "deploy.sh waits for dependencies");
assert.ok(deploy.indexOf("==> dependencies") < deploy.indexOf('echo "--> [$tier] $app"'));

const order = execFileSync(resolve(kubeDir, "deploy.sh"), ["--list"], { encoding: "utf8" })
  .trim()
  .split("\n")
  .map((line) => line.split("\t")[1]);
for (const app of ["media", "immich", "immich-machine-learning"]) {
  for (const dep of ["istio", "intel-gpu-plugin"]) {
    assert.ok(order.indexOf(dep) < order.indexOf(app), `${dep} must deploy before ${app}`);
  }
}

const deployment = (file, name) => {
  const text = readFileSync(resolve(kubeDir, "templates", file), "utf8");
  return text.split(/^---\s*$/m).find((doc) => /^kind: Deployment$/m.test(doc) && new RegExp(`^  name: ${name}$`, "m").test(doc));
};
for (const [file, name] of [
  ["media.yaml", "plex"],
  ["media.yaml", "tdarr"],
  ["immich.yaml", "immich-server"],
  ["immich-ml.yaml", "immich-machine-learning"],
]) {
  assert.match(deployment(file, name), /heywoodlh\.io\/cascade: always/, `${name} waits for its dependencies at boot`);
}
assert.match(readFileSync(resolve(kubeDir, "templates/intel-gpu-plugin.yaml"), "utf8"), /priorityClassName: system-node-critical/);
const kubeFlake = readFileSync(resolve(kubeDir, "flake.nix"), "utf8");
assert.match(kubeFlake, /connect\.priorityClassName = "system-cluster-critical";/);
assert.match(kubeFlake, /operator = \{\n\s+create = true;\n\s+priorityClassName = "system-cluster-critical";/);

assert.match(script, /\$dry_run \|\| drain/, "down waits for parked pods to exit");
assert.match(script, /  drain\) drain ;;/);
assert.match(deploy, /"\$root_dir\/cascade\.sh" drain/, "deploy.sh --cold waits for parked pods to exit");
assert.ok(deploy.indexOf('"$root_dir/cascade.sh" drain') < deploy.indexOf("==> apply"));
assert.match(module, /CASCADE_DRAIN_TIMEOUT = toString cascadeCfg\.drainTimeout;/);
assert.match(module, /TimeoutStopSec = cascadeCfg\.drainTimeout \+ 120;/, "the stop hook outlives the drain");

for (const [file, name] of [
  ["fleetdm.yaml", "fleet-mysql"],
  ["fleetdm.yaml", "fleet-redis"],
  ["immich.yaml", "immich-database"],
  ["immich.yaml", "immich-redis"],
  ["kodus.yaml", "kodus-postgres"],
  ["kodus.yaml", "kodus-mongodb"],
  ["kodus.yaml", "kodus-rabbitmq"],
  ["metasploit.yaml", "metasploit-database"],
  ["miniflux.yaml", "miniflux-db"],
  ["rocketchat.yaml", "rocketchat-db"],
  ["rsshub.yaml", "rsshub-redis"],
]) {
  const text = readFileSync(resolve(kubeDir, "templates", file), "utf8");
  const doc = text.split(/^---\s*$/m).find((d) => /^kind: (Deployment|StatefulSet)$/m.test(d) && new RegExp(`^  name: ${name}$`, "m").test(d));
  assert.match(doc, /terminationGracePeriodSeconds: 120/, `${name} gets time to flush on shutdown`);
}

assert.match(script, /^max_inflight="\$\{CASCADE_MAX_INFLIGHT:-4\}"$/m);
assert.match(script, /^fail_fast="\$\{CASCADE_FAIL_FAST:-120\}"$/m);
assert.match(script, /watch_rollout "\$ns" "\$kind\/\$name" &/, "up restores overlap");
assert.match(script, /wait -n -p pid/);
for (const reason of ["CrashLoopBackOff", "ImagePullBackOff", "CreateContainerConfigError"]) {
  assert.ok(script.includes(`"${reason}"`), `fail fast on ${reason}`);
}
assert.match(module, /CASCADE_MAX_INFLIGHT = toString cascadeCfg\.maxInflight;/);
assert.match(module, /CASCADE_FAIL_FAST = toString cascadeCfg\.failFast;/);

const render = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
assert.match(render, /nix build --no-link --json "\$\{installables\[@\]\}"/, "render evaluates once and builds in parallel");
