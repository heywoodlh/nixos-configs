import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const kubeDir = resolve(import.meta.dirname, "..");
const immich = readFileSync(resolve(kubeDir, "templates/immich.yaml"), "utf8");
const immichMl = readFileSync(resolve(kubeDir, "templates/immich-ml.yaml"), "utf8");
const media = readFileSync(resolve(kubeDir, "templates/media.yaml"), "utf8");
const webui = readFileSync(resolve(kubeDir, "templates/open-webui.yaml"), "utf8");

const istioOnly = /namespaceSelector:\s*\n\s+matchLabels:\s*\n\s+kubernetes\.io\/metadata\.name: istio-system/;

for (const [name, doc] of [
  ["immich", immich],
  ["immich-machine-learning", immichMl],
]) {
  assert.match(doc, /automountServiceAccountToken: false/, `${name} must not mount a service account token`);
  assert.match(doc, /seccompProfile:\s*\n\s+type: RuntimeDefault/, `${name} must use the runtime seccomp profile`);
}

assert.match(immich, /name: immich-server\s*\n\s+namespace: @namespace@\s*\n[\s\S]*?kind: NetworkPolicy/);
assert.match(immich, /name: immich-database\s*\n\s+namespace: @namespace@/, "database needs its own policy");
assert.match(immich, /name: immich-redis\s*\n\s+namespace: @namespace@/, "redis needs its own policy");
assert.match(immich, /name: immich-machine-learning\s*\n\s+namespace: @namespace@/, "ml needs its own policy");
assert.equal((immich.match(/kind: NetworkPolicy/g) ?? []).length, 4);
assert.equal((immich.match(istioOnly) ?? []).length, 1, "only the API accepts gateway ingress");
assert.doesNotMatch(immich, /status:\n\s+loadBalancer/, "the immich Service is ClusterIP only");

assert.match(immich, /- sh\s*\n\s+- -c\s*\n\s+- redis-cli ping/, "redis probe must run through a shell");
assert.doesNotMatch(immich, /redis-cli ping \|\| exit 1/, "redis probe must not exec a shell pipeline directly");

assert.match(media, /name: plex\s*\n\s+namespace: @namespace@[\s\S]*?kind: NetworkPolicy/);
assert.equal((media.match(/kind: NetworkPolicy/g) ?? []).length, 1);
assert.equal((media.match(istioOnly) ?? []).length, 1, "plex accepts gateway ingress only");
assert.match(media, /app: tautulli\s*\n\s+ports:/, "tautulli may poll plex");
assert.match(media, /app: seerr\s*\n\s+ports:/, "seerr may sync libraries from plex");
assert.match(media, /- name: media\s*\n\s+mountPath: \/media\/home-media\s*\n\s+readOnly: true/, "the media library must be read-only for plex");
assert.match(media, /- name: plex-letsencrypt\s*\n\s+mountPath: \/letsencrypt\s*\n\s+readOnly: true/);
assert.doesNotMatch(
  media,
  /- name: letsencrypt\n\s+image: docker\.io\/certbot/,
  "the plex pod must not run the certbot init container",
);
assert.doesNotMatch(media, /image: docker\.io\/certbot\/dns-cloudflare:latest/);
assert.doesNotMatch(media, /image: docker\.io\/alpine\/git:latest/);
assert.doesNotMatch(media, /hosts:\n\s+- "\*"/, "no wildcard gateway server or route");

assert.doesNotMatch(immichMl, /tailscale\.com\/expose/, "the unauthenticated ML API must not be published");
assert.match(webui, /spec:\n\s+type: ClusterIP/, "open-webui must not publish a node port");
assert.match(webui, /tailscale\.com\/expose: "true"/, "open-webui keeps its tailnet exposure");
