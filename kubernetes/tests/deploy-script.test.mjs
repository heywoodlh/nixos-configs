import assert from "node:assert/strict";
import { existsSync, readFileSync, statSync } from "node:fs";
import { resolve } from "node:path";
import { execFileSync } from "node:child_process";

const kubeDir = resolve(import.meta.dirname, "..");
const scriptPath = resolve(kubeDir, "deploy.sh");
const script = readFileSync(scriptPath, "utf8");

assert.ok(statSync(scriptPath).mode & 0o111, "deploy.sh must be executable");
assert.match(script, /^#!\/usr\/bin\/env bash\n/);
assert.match(script, /set -euo pipefail/);

for (const phase of ["render", "prune", "bootstrap", "quiesce", "apply"]) {
  assert.ok(script.includes(`==> ${phase}`), `deploy.sh must have a ${phase} phase`);
}
assert.ok(script.indexOf("==> bootstrap") < script.indexOf("==> quiesce"));
assert.ok(script.indexOf("==> quiesce") < script.indexOf("==> apply"));
assert.match(script, /\(cd "\$root_dir" && \.\/render\.sh\)/);

for (const entry of [
  "gaming deployment/redm",
  "gaming deployment/skyrim-together",
  "gaming deployment/minecraft-bedrock",
  "gaming deployment/minecraft-java",
  "gaming deployment/palworld",
  "default deployment/gods-eye-view",
  "open-webui deployment/open-webui-deployment",
  "open-webui service/open-webui",
  "tailscale limitrange/defaults",
]) {
  assert.ok(script.includes(entry), `deploy.sh must prune ${entry}`);
}
assert.match(script, /stale_rbac=\(admin cert-manager cloudflared default media monitoring\)/);
assert.match(script, /select\(\.kind == "Job"\)/, "stuck Job pods are pruned");
assert.match(script, /confirm "Delete the resources above\?"/);
assert.match(script, /confirm "Scale the workloads above to 0\?"/);

assert.match(script, /bootstrap=\(priority-classes limit-ranges namespaces\)/);
assert.match(script, /grep -l '\^kind: Namespace' "\$root_dir"\/manifests\/\*\.yaml/);
assert.match(script, /"\$root_dir\/cascade\.sh" rollout "\$ns" "\$kind\/\$name" --timeout "\$timeout" --fail-fast "\$fail_fast"/);
assert.match(script, /inflight\[\$!\]=/, "rollouts are watched in the background");
assert.match(script, /while \(\(\$\{#inflight\[@\]\} >= max_inflight\)\); do/, "at most --max-inflight rollouts at once");
assert.match(script, /^max_inflight=4$/m);
assert.match(script, /^fail_fast=120$/m);
assert.match(script, /kubectl proxy --port=0 --address=127\.0\.0\.1/, "authenticates once through a local proxy");
assert.match(script, /trap cleanup EXIT/, "the proxy and watchers stop with the script");
assert.doesNotMatch(script, /replicas_of|recalled \(/, "per-workload lookups are batched");
assert.match(script, /"\$root_dir\/cascade\.sh" gate --max-cpu "\$max_cpu" --max-memory "\$max_memory"/, "the cascade is gated on node CPU and memory");

for (const flag of [
  "--dry-run",
  "--cold",
  "--restart",
  "--from",
  "--only",
  "--no-delete",
  "--no-render",
  "--continue-on-error",
  "--timeout",
  "--settle",
  "--max-cpu",
  "--max-memory",
  "--max-inflight",
  "--fail-fast",
  "--no-proxy",
  "--calm-timeout",
]) {
  assert.ok(script.includes(flag), `deploy.sh must support ${flag}`);
}

const rows = execFileSync(scriptPath, ["--list"], { encoding: "utf8" })
  .trim()
  .split("\n")
  .map((line) => line.split("\t"));
const order = rows.map(([, app]) => app);
const tiers = rows.map(([tier]) => tier);
const tierRank = { bootstrap: 0, infra: 1, priority: 2, rest: 3 };
assert.deepEqual(order.slice(0, 3), ["priority-classes", "limit-ranges", "namespaces"]);
for (let i = 1; i < tiers.length; i++) {
  assert.ok(tierRank[tiers[i - 1]] <= tierRank[tiers[i]], `tiers out of order at ${order[i]}`);
}
const rest = order.filter((_, i) => tiers[i] === "rest");
assert.deepEqual(rest, [...rest].sort(), "unprioritized apps go alphabetically");
for (const retired of ["redm", "skyrim-together", "minecraft-bedrock", "minecraft-java", "palworld", "gods-eye-view", "open-webui"]) {
  assert.ok(!order.includes(retired), `${retired} must not be applied`);
}

if (existsSync(resolve(kubeDir, "manifests/media.yaml"))) {
  const priority = order.filter((_, i) => tiers[i] === "priority");
  const expected = ["media", "tailscale-dns-bridge", "syncthing", "attic", "cloudflared", "ntfy"];
  assert.deepEqual(priority.slice(0, expected.length), expected, "prioritized apps follow PriorityClass values");
  assert.equal(priority.at(-1), "duplicati");
}

const cd = readFileSync(resolve(kubeDir, "..", ".github/workflows/kubernetes-cd.yaml"), "utf8");
assert.match(cd, /\.\/deploy\.sh -y --no-render --no-delete --continue-on-error/, "CD applies through the cascade");
assert.doesNotMatch(cd, /--cold/, "CD never parks workloads");
assert.doesNotMatch(cd, /for file in \.\/manifests\/\*\.yaml/);

const render = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
assert.match(render, /if \[\[ -n "\$\{1\}" \]\]\nthen\n\s+out="\$\(nix build --no-link --print-out-paths "\$\{root_dir\}#\$\{1\}"\)"\n\s+cat "\$\{out\}"/, "a single app renders to stdout");
