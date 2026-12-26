import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const template = readFileSync(resolve(kubeDir, "templates/modsync.yaml"), "utf8");
const manifestPath = resolve(kubeDir, "manifests/modsync.yaml");
const manifest = existsSync(manifestPath) ? readFileSync(manifestPath, "utf8") : "";

for (const deployment of [template, manifest].filter(Boolean)) {
  assert.match(deployment, /kind: ServiceAccount[\s\S]*?automountServiceAccountToken: false/);
  assert.match(deployment, /tailscale\.com\/expose: "true"/);
  assert.match(deployment, /tailscale\.com\/hostname: "@tailscale_hostname@"|tailscale\.com\/hostname: "mods"/);
  assert.match(deployment, /hostPath:\n\s+path: @hostfolder@|hostPath:\n\s+path: \/media\/services_pool\/mods/);
  assert.match(deployment, /kubernetes\.io\/hostname: @nodename@|kubernetes\.io\/hostname: homelab/);
  assert.match(deployment, /runAsNonRoot: true[\s\S]*?runAsUser: 1000[\s\S]*?runAsGroup: 1000/);
  assert.match(deployment, /allowPrivilegeEscalation: false/);
  assert.match(deployment, /seccompProfile:\n\s+type: RuntimeDefault/);
  assert.match(deployment, /- name: web[\s\S]*?- name: sftp/);
  assert.match(deployment, /rclone serve sftp \/data/);
  assert.match(deployment, /--authorized-keys \/keys\/authorized_keys/);
  assert.match(deployment, /kind: NetworkPolicy[\s\S]*?kubernetes\.io\/metadata\.name: tailscale/);
  assert.match(deployment, /kind: NetworkPolicy[\s\S]*?kubernetes\.io\/metadata\.name: cloudflared/);
  assert.match(deployment, /configMap:\n\s+name: modsync-app/);
}

if (manifest) {
  assert.doesNotMatch(manifest, /@[a-z_]+@/);
  assert.match(manifest, /MODSYNC_HOST\n\s+value: "mods\.barn-banana\.ts\.net"/);
}
