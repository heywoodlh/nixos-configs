import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const tplDir = resolve(kubeDir, "templates");

function containerItems(text) {
  const lines = text.split("\n");
  const items = [];
  for (let i = 0; i < lines.length; i++) {
    const block = /^(\s*)(init)?containers:\s*$/.exec(lines[i]);
    if (!block) continue;
    const base = block[1].length;
    let itemIndent = null;
    let cur = null;
    for (let j = i + 1; j < lines.length; j++) {
      const line = lines[j];
      if (!line.trim()) continue;
      const indent = line.length - line.trimStart().length;
      const dash = /^(\s*)-\s+\S/.exec(line);
      if (itemIndent === null) {
        if (dash && indent >= base) itemIndent = indent;
        else if (indent <= base) break;
        else continue;
      }
      if (indent < itemIndent || (indent === itemIndent && !dash)) break;
      if (dash && indent === itemIndent) {
        if (cur) items.push(cur);
        cur = { indent, lines: [line] };
        continue;
      }
      if (cur) cur.lines.push(line);
    }
    if (cur) items.push(cur);
  }
  return items;
}

function prop(item, key) {
  const pad = " ".repeat(item.indent + 2);
  return item.lines.some((l) => l === `${pad}${key}:`);
}

function subHas(item, section, key) {
  const pad = " ".repeat(item.indent + 2);
  let inSection = false;
  for (const line of item.lines) {
    if (line === `${pad}  ${section}:`) {
      inSection = true;
      continue;
    }
    if (inSection) {
      if (!line.startsWith(`${pad}    `)) break;
      if (line.startsWith(`${pad}    ${key}:`)) return true;
    }
  }
  return false;
}

const skip = new Set(["namespaces.yaml", "priority-classes.yaml", "cleanup.yaml"]);
const infra = new Set([
  "coredns.yaml",
  "fuse-device-plugin.yaml",
  "intel-device-plugin.yaml",
  "intel-gpu-plugin.yaml",
  "kubevirt.yaml",
  "longhorn.yaml",
  "metrics-server.yaml",
]);
const failures = [];
for (const file of readdirSync(tplDir).filter((f) => f.endsWith(".yaml") && !skip.has(f))) {
  const text = readFileSync(resolve(tplDir, file), "utf8");
  for (const doc of text.split(/^---\s*$/m)) {
    const important = infra.has(file) || /^\s*priorityClassName:/m.test(doc);
    for (const item of containerItems(doc)) {
      const label = item.lines[0].trim();
      if (subHas(item, "limits", "cpu")) failures.push(`${file}: ${label} sets a cpu limit`);
      for (const key of ["cpu", "memory"]) {
        if (subHas(item, "limits", key) && !subHas(item, "requests", key)) {
          failures.push(`${file}: ${label} limits ${key} without requesting it`);
        }
      }
      if (important) {
        if (!subHas(item, "requests", "cpu") || !subHas(item, "requests", "memory")) {
          failures.push(`${file}: ${label} is prioritized but missing cpu/memory requests`);
        }
        if (!subHas(item, "limits", "memory")) failures.push(`${file}: ${label} is prioritized but missing a memory limit`);
      } else if (subHas(item, "requests", "cpu") || subHas(item, "requests", "memory")) {
        failures.push(`${file}: ${label} is not prioritized but reserves cpu/memory`);
      }
    }
  }
}
assert.deepEqual(failures, [], `resource policy violations:\n${failures.join("\n")}`);

const priorities = {
  "media.yaml": "media",
  "tailscale-dns-bridge.yaml": "tailscale",
  "syncthing.yaml": "syncthing",
  "attic.yaml": "attic",
  "cloudflared.yaml": "cloudflared",
  "ntfy.yaml": "ntfy",
  "immich.yaml": "immich",
  "immich-ml.yaml": "immich",
  "protonmail-bridge.yaml": "mail",
  "davmail.yaml": "mail",
  "beeper-bridges.yaml": "beeper",
  "duplicati.yaml": "duplicati",
};
for (const [file, pc] of Object.entries(priorities)) {
  const text = readFileSync(resolve(tplDir, file), "utf8");
  assert.match(text, new RegExp(`priorityClassName: ${pc}`), `${file} must use priorityClassName ${pc}`);
}

const classes = readFileSync(resolve(tplDir, "priority-classes.yaml"), "utf8");
for (const [name, value] of [
  ["media", 1000000],
  ["tailscale", 900000],
  ["syncthing", 800000],
  ["attic", 700000],
  ["cloudflared", 600000],
  ["ntfy", 500000],
  ["immich", 400000],
  ["mail", 300000],
  ["beeper", 200000],
  ["duplicati", 100000],
]) {
  assert.match(classes, new RegExp(`name: ${name}\\nvalue: ${value}\\n`), `priority class ${name} must have value ${value}`);
}
assert.doesNotMatch(classes, /globalDefault: true/, "no priority class may be the global default");

// LimitRange defaultRequest only covers containers that set no limits
const ranges = readFileSync(resolve(tplDir, "limit-ranges.yaml"), "utf8");
assert.doesNotMatch(ranges, /^\s+default:\s*$/m, "limit ranges must not default a limit");
assert.doesNotMatch(ranges, /namespace: kubevirt/, "kubevirt namespaces are not deployed");
assert.match(ranges, /defaultRequest:\s*\n\s+cpu: 20m\n\s+memory: 64Mi/);
for (const ns of ["default", "media", "monitoring", "machine-learning", "gaming", "security", "syncthing"]) {
  assert.match(ranges, new RegExp(`namespace: ${ns}\n`), `namespace ${ns} needs a LimitRange`);
}
assert.equal((ranges.match(/kind: LimitRange/g) ?? []).length, 22);
assert.doesNotMatch(ranges, /namespace: tailscale\n/, "the Tailscale operator sets pod-level requests a LimitRange default would exceed");

const flakeSrc = readFileSync(resolve(kubeDir, "flake.nix"), "utf8");
assert.match(flakeSrc, /limit-ranges = mkKubeDrv "limit-ranges"/);
const renderSrc = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
assert.match(renderSrc, /^\s+"limit-ranges"$/m);

const bridge = readFileSync(resolve(tplDir, "tailscale-dns-bridge.yaml"), "utf8");
assert.match(bridge, /name: TS_EXTRA_ARGS\n\s+value: "--accept-routes=false"/, "the DNS bridge must not route the cluster service CIDR (advertised by coredns-router) over the tailnet");
assert.match(bridge, /ip rule add to 10\.43\.0\.0\/16 lookup main pref 5000/, "cluster services bypass tailnet routes even when Tailscale's saved prefs accept routes");
const kubeCoredns = readFileSync(resolve(tplDir, "kube-system-coredns.yaml"), "utf8");
assert.match(kubeCoredns, /name: coredns-custom\n/, "customize k3s CoreDNS through coredns-custom, which k3s never overwrites");
assert.doesNotMatch(kubeCoredns, /^  name: coredns$/m, "k3s owns kube-system/coredns");
assert.match(kubeCoredns, /tailscale\.server: \|\n\s+ts\.net:53 \{[\s\S]*forward \. 10\.43\.0\.15/);
