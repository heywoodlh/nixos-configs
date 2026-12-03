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
const failures = [];
for (const file of readdirSync(tplDir).filter((f) => f.endsWith(".yaml") && !skip.has(f))) {
  const text = readFileSync(resolve(tplDir, file), "utf8");
  for (const item of containerItems(text)) {
    const label = item.lines[0].trim();
    if (!prop(item, "resources")) {
      failures.push(`${file}: ${label} missing resources`);
      continue;
    }
    for (const section of ["requests", "limits"]) {
      if (!subHas(item, section, "cpu") || !subHas(item, section, "memory")) {
        failures.push(`${file}: ${label} missing ${section} cpu/memory`);
      }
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
