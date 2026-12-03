import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const render = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
const appsPath = resolve(kubeDir, "manifests/apps.yaml");
const apps = existsSync(appsPath) ? readFileSync(appsPath, "utf8") : "";

for (const app of ["tailscale-mullvad-socks-router", "redm", "skyrim-together", "minecraft-bedrock", "minecraft-java", "palworld", "dev", "gods-eye-view", "open-webui"]) {
  assert.doesNotMatch(render, new RegExp(`"${app}"`), `${app} must not be in the render list`);
  assert.doesNotMatch(apps, new RegExp(`name: ${app}`), `${app} must not be deployed`);
}
