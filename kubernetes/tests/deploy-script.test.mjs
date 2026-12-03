import assert from "node:assert/strict";
import { readFileSync, statSync } from "node:fs";
import { resolve } from "node:path";
import { execFileSync } from "node:child_process";

const kubeDir = resolve(import.meta.dirname, "..");
const scriptPath = resolve(kubeDir, "deploy.sh");
const script = readFileSync(scriptPath, "utf8");

assert.ok(statSync(scriptPath).mode & 0o111, "deploy.sh must be executable");
assert.match(script, /^#!\/usr\/bin\/env bash\n/);
assert.match(script, /set -euo pipefail/);

// render -> prune -> apply
assert.match(script, /==> render/);
assert.match(script, /==> prune/);
assert.match(script, /==> apply/);
assert.match(script, /\(cd "\$root_dir" && \.\/render\.sh\)/);

// prunes exactly what the hardening PRs retired
for (const entry of [
  "gaming deployment/redm",
  "gaming deployment/skyrim-together",
  "gaming deployment/minecraft-bedrock",
  "gaming deployment/minecraft-java",
  "gaming deployment/palworld",
  "default deployment/gods-eye-view",
  "open-webui deployment/open-webui-deployment",
  "open-webui service/open-webui",
]) {
  assert.ok(script.includes(entry), `deploy.sh must prune ${entry}`);
}
assert.match(script, /stale_rbac=\(admin cert-manager cloudflared default media monitoring\)/);

// phase ordering mirrors CI, with cluster-scoped bootstrap objects first
assert.match(script, /bootstrap=\(priority-classes limit-ranges namespaces\)/);
assert.ok(script.includes("grep -oP '^\\s+\"\\K[^\"]+' | sort"), "apps come from render.sh, sorted");

// namespaces from every manifest are applied before limit ranges / workloads
assert.match(script, /grep -l '\^kind: Namespace' "\$root_dir"\/manifests\/\*\.yaml/);
assert.ok(script.indexOf("==> namespaces") < script.indexOf("==> apply"), "namespaces must be applied before workloads");

// waits for each workload before moving on
assert.match(script, /kubectl -n "\$ns" rollout status "\$kind\/\$name" --timeout="\$timeout"/);
assert.match(script, /--timeout/);

// safety valves
assert.match(script, /--dry-run/);
assert.match(script, /--from/);
assert.match(script, /--only/);
assert.match(script, /--no-delete/);
assert.match(script, /--no-render/);
assert.match(script, /--continue-on-error/);
assert.match(script, /confirm "Delete the resources above\?"/);

const order = execFileSync(scriptPath, ["--list"], { encoding: "utf8" }).trim().split("\n");
assert.deepEqual(order.slice(0, 3), ["priority-classes", "limit-ranges", "namespaces"]);
assert.deepEqual(order.slice(3), [...order.slice(3)].sort(), "workload order must match the CI glob order");
for (const retired of ["redm", "skyrim-together", "minecraft-bedrock", "minecraft-java", "palworld", "gods-eye-view", "open-webui"]) {
  assert.ok(!order.includes(retired), `${retired} must not be applied`);
}
