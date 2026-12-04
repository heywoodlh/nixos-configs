import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const harbor = readFileSync(resolve(kubeDir, "harbor.nix"), "utf8");

assert.doesNotMatch(harbor, /kind: Service\n/, "Tailscale exposure goes on the chart's own harbor Service");
assert.match(harbor, /type = "nodePort";/);
assert.match(harbor, /ports\.http\.nodePort = 30002;\n\s+annotations = \{\n\s+"tailscale\.com\/expose" = "true";\n\s+"tailscale\.com\/hostname" = "harbor";\n\s+"tailscale\.com\/tags" = "tag:http";/);
assert.match(harbor, /builtins\.readFile \.\/harbor-proxy-cache\.py/);
assert.match(harbor, /secretEnv "DOCKERHUB_TOKEN" "harbor-dockerhub" "password"/);

const script = readFileSync(resolve(kubeDir, "harbor-proxy-cache.py"), "utf8");
for (const [name, type] of [["dockerhub", "docker-hub"], ["ghcr", "github-ghcr"], ["quay", "quay"]]) {
  assert.match(script, new RegExp(`"name": "${name}", "type": "${type}"`), `${name} proxy cache project`);
}
assert.match(script, /"metadata": \{"public": "true"\}/, "containerd pulls anonymously, so proxy projects are public");

const host = readFileSync(resolve(kubeDir, "..", "nixos/hosts/homelab.nix"), "utf8");
assert.match(host, /harbor = "http:\/\/127\.0\.0\.1:30002";/, "homelab pulls through the local NodePort");
for (const [registry, project] of [["docker.io", "dockerhub"], ["ghcr.io", "ghcr"], ["quay.io", "quay"]]) {
  assert.match(host, new RegExp(`"${registry.replace(".", "\\.")}" = proxy "${project}";`), `${registry} mirrors through ${project}`);
}
assert.match(harbor, /database\.external\.existingSecret = "harbor-chart-database-password";/);
