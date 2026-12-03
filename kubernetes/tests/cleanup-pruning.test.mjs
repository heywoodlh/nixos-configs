import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const cleanup = readFileSync(resolve(kubeDir, "templates/cleanup.yaml"), "utf8");
const media = readFileSync(resolve(kubeDir, "templates/media.yaml"), "utf8");
const flake = readFileSync(resolve(kubeDir, "flake.nix"), "utf8");
const render = readFileSync(resolve(kubeDir, "render.sh"), "utf8");

assert.match(cleanup, /schedule: "30 4 \* \* \*"/);
assert.match(cleanup, /timeZone: America\/Denver/);
assert.match(cleanup, /concurrencyPolicy: Forbid/);

// terminal phases only: a crash loop must stay visible, never be swept
assert.match(cleanup, /status\.phase=\$phase/);
assert.match(cleanup, /for phase in Succeeded Failed/);
assert.doesNotMatch(cleanup, /phase!?=Running/);
assert.doesNotMatch(cleanup, /kubectl -n "\$ns" delete pod/);
assert.match(cleanup, /--force --grace-period=0/);
assert.match(cleanup, /cleanup\.heywoodlh\.com\/skip!=true/);

assert.match(cleanup, /resource: "pods"|resources: \["pods"\]/);
assert.doesNotMatch(cleanup, /resources: \["\*"\]/);
assert.match(cleanup, /verbs: \["list", "delete"\]/);
assert.doesNotMatch(cleanup, /verb.*deletecollection/i);

const namespaces = cleanup
  .match(/value: "([a-z- ]+)"/)[1]
  .split(" ")
  .sort();
const bound = [...cleanup.matchAll(/kind: RoleBinding\s*\nmetadata:\s*\n\s+name: cleanup\s*\n\s+namespace: (\S+)/g)]
  .map((m) => m[1])
  .sort();
assert.deepEqual(bound, namespaces, "RoleBindings must match the NAMESPACES sweep list");

assert.match(cleanup, /pod-security\.kubernetes\.io\/enforce: restricted/);
assert.match(cleanup, /runAsNonRoot: true/);
assert.match(cleanup, /readOnlyRootFilesystem: true/);

assert.match(cleanup, /ttlSecondsAfterFinished: 3600/);
assert.match(media, /ttlSecondsAfterFinished: 86400/);

assert.match(flake, /cleanup = mkKubeDrv "cleanup"/);
assert.match(flake, /docker\.io\/alpine\/k8s:1\.34\.1@sha256:[0-9a-f]{64}/);
assert.match(render, /^\s+"cleanup"$/m);
