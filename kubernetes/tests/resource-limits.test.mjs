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
      if (!line.startsWith(`${pad}  `)) break;
      if (line.startsWith(`${pad}    ${key}:`)) return true;
    }
  }
  return false;
}

const skip = new Set(["namespaces.yaml", "priority-classes.yaml", "cleanup.yaml"]);
// Only these workloads pin requests; everywhere else Kubernetes copies the
// limit into the request, which is the intended behaviour.
const REQUESTS_FILES = new Set(["media.yaml", "syncthing.yaml", "duplicati.yaml"]);
const REQUESTS_CONTAINERS = new Set(["media.yaml/plex", "syncthing.yaml/syncthing", "duplicati.yaml/duplicati"]);
const failures = [];
for (const file of readdirSync(tplDir).filter((f) => f.endsWith(".yaml") && !skip.has(f))) {
  const text = readFileSync(resolve(tplDir, file), "utf8");
  for (const item of containerItems(text)) {
    const label = item.lines[0].trim();
    if (!prop(item, "resources")) {
      failures.push(`${file}: ${label} missing resources`);
      continue;
    }
    if (!subHas(item, "limits", "cpu") || !subHas(item, "limits", "memory")) {
      failures.push(`${file}: ${label} missing limits cpu/memory`);
    }
    const nameMatch = new RegExp(`^\\s*(?:-\\s+)?name:\\s*(\\S+)\\s*$`, "m").exec(item.lines.join("\n"));
    const container = nameMatch ? nameMatch[1] : "?";
    const wantsRequests = REQUESTS_CONTAINERS.has(`${file}/${container}`);
    if (wantsRequests && (!subHas(item, "requests", "cpu") || !subHas(item, "requests", "memory"))) {
      failures.push(`${file}: ${label} missing requests cpu/memory`);
    }
  }
}
assert.deepEqual(failures, [], `containers without explicit cpu/memory requests and limits:\n${failures.join("\n")}`);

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

// only media/plex, syncthing and duplicati may pin cpu/memory requests
for (const file of readdirSync(tplDir).filter((f) => f.endsWith(".yaml") && !skip.has(f) && !REQUESTS_FILES.has(f))) {
  const text = readFileSync(resolve(tplDir, file), "utf8");
  const pinned = /^\s*requests:\s*\n\s+(cpu|memory):/m.test(text);
  assert.equal(pinned, false, `${file} must not pin cpu/memory requests`);
}
assert.equal((readFileSync(resolve(tplDir, "media.yaml"), "utf8").match(/^\s*requests:\s*\n\s+cpu:/gm) ?? []).length, 1, "only plex pins requests in media");

// limits-only manifests rely on a LimitRange defaultRequest for scheduling
const ranges = readFileSync(resolve(tplDir, "limit-ranges.yaml"), "utf8");
assert.doesNotMatch(ranges, /^\s+default:\s*$/m, "limit ranges must not default a limit");
assert.doesNotMatch(ranges, /namespace: kubevirt/, "kubevirt namespaces are not deployed");
assert.match(ranges, /defaultRequest:\s*\n\s+cpu: 20m\n\s+memory: 64Mi/);
for (const ns of ["default", "media", "monitoring", "machine-learning", "gaming", "security", "syncthing"]) {
  assert.match(ranges, new RegExp(`namespace: ${ns}\n`), `namespace ${ns} needs a LimitRange`);
}
assert.equal((ranges.match(/kind: LimitRange/g) ?? []).length, 23);

const flakeSrc = readFileSync(resolve(kubeDir, "flake.nix"), "utf8");
assert.match(flakeSrc, /limit-ranges = mkKubeDrv "limit-ranges"/);
const renderSrc = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
assert.match(renderSrc, /^\s+"limit-ranges"$/m);
