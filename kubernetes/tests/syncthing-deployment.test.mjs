import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const template = readFileSync(resolve(kubeDir, "templates/syncthing.yaml"), "utf8");
const manifestPath = resolve(kubeDir, "manifests/syncthing.yaml");
const manifest = existsSync(manifestPath) ? readFileSync(manifestPath, "utf8") : "";

for (const deployment of [template, manifest].filter(Boolean)) {
  assert.match(deployment, /spec:\n  replicas: (?:@replicas@|1)\n  strategy:\n    type: Recreate\n  selector:/);
}
