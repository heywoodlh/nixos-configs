import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
let rootDir = kubeDir;
while (!existsSync(resolve(rootDir, "home/base.nix")) && rootDir !== "/") {
  rootDir = resolve(rootDir, "..");
}
const template = readFileSync(resolve(kubeDir, "templates/lmstudio.yaml"), "utf8");
const flake = readFileSync(resolve(kubeDir, "flake.nix"), "utf8");
const render = readFileSync(resolve(kubeDir, "render.sh"), "utf8");
const homeBase = readFileSync(resolve(rootDir, "home/base.nix"), "utf8");
const llmModule = readFileSync(resolve(rootDir, "home/modules/llm.nix"), "utf8");

assert.match(template, /name: lmstudio/);
assert.match(template, /tailscale\.com\/hostname: "llm"/);
assert.match(template, /tailscale\.com\/tags: "tag:adminhttp"/);
assert.match(template, /containerPort: 1234/);
assert.match(template, /lms daemon up/);
assert.match(template, /lms get --yes --gguf "@model@"/);
assert.match(template, /lms load "@model@" --identifier "@model@" --context-length @model_context_length@ --gpu 1 --yes/);
assert.match(template, /lms server start --port 1234 --bind 0\.0\.0\.0/);
assert.match(template, /exec tail -f \/dev\/null/);
assert.doesNotMatch(template, /exec lms server start/);
assert.match(template, /name: AUTO_GPU/);
assert.match(template, /resources:\n\s+limits:\n\s+cpu: "8"\n\s+memory: "32Gi"/, "lmstudio declares limits only");
assert.doesNotMatch(template, /^\s+requests:$/m, "requests come from the LimitRange");
assert.match(flake, /lmstudio = mkKubeDrv "lmstudio"/);
assert.match(flake, /model = "google\/gemma-4-e4b"/);
assert.match(render, /"lmstudio"/);
assert.doesNotMatch(render, /"llama-swap"/);
assert.match(homeBase, /pi\.extraConf =/);
assert.match(homeBase, /homelab =/);
assert.match(homeBase, /baseUrl = "http:\/\/llm\.barn-banana\.ts\.net\/v1"/);
assert.match(llmModule, /providers =\s*[\s\S]*?cfg\.pi\.extraConf/);
