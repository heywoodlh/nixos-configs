# kubernetes layout

- `flake.nix`: stores variables for the deployments.
- `templates`: stores templated Kubernetes manifests.
- `manifests`: rendered output, gitignored. CI renders it and applies it
  directly; never commit this directory.
- `render.sh`: helper script to render manifests. Apps that should be deployed
  must be added to the `applications` array in `render.sh`.
- `modsync/`: source for the modsync web app; `flake.nix` reads it into the
  app's ConfigMap.

## How deployments are defined

- Each application has a template in `templates/<app>.yaml` using
  `@placeholder@` tokens (e.g. `@namespace@`, `@image@`, `@hostfolder@`).
- Each application is declared in `kubernetes/flake.nix` under the `apps`
  attribute set as `mkKubeDrv "<app>" { src = ./templates/<app>.yaml; ... }`.
  Every `mkKubeDrv` argument named like a placeholder in the template is
  substituted into the rendered manifest (this is `pkgs.substituteAll`, so an
  argument named `namespace` fills `@namespace@`).
- Rendered output lands in `manifests/<app>.yaml`. That directory is generated
  and gitignored on `main`; `kubernetes-cd.yaml` renders it and applies every
  file with `kubectl apply`. Never hand-edit `manifests/` — edit the template
  and re-render.
- Images must be pinned to explicit immutable tags (never `latest`). Verify
  the tag exists in the registry manifest (and its architecture matches the
  node) before referencing it.

## Resources and priority

- Only prioritized workloads reserve resources. A workload is prioritized when
  its pod sets `priorityClassName` (classes live in
  `templates/priority-classes.yaml`) or it is cluster plumbing (CoreDNS,
  device plugins, metrics-server). Its containers set CPU and memory
  `requests` plus a memory `limit`.
- Everything else sets no CPU/memory requests or limits; the per-namespace
  `LimitRange` gives it a tiny default request, so it schedules cheaply and is
  evicted first under pressure. Extended resources (`gpu.intel.com/i915`,
  `github.com/fuse`) are still declared wherever they are used.
- Never set a CPU limit: it throttles pods even when the node is idle.
- Never set a limit without the matching request: Kubernetes copies the limit
  into the request, which reserves the full limit and can leave every pod
  Pending.
- To make a workload important, give it a PriorityClass first, then requests
  sized to its steady-state usage.

## Storage

- New deployments store persistent data on a hostPath under
  `/media/data-ssd/<app>`; do not use PersistentVolumeClaims for new state.
- Every workload with a hostPath pins the node that owns the path with
  `nodeSelector: kubernetes.io/hostname: @nodename@`. Never leave a hostPath
  pod schedulable on hosts without the data.
- Declare `hostfolder = "/media/data-ssd/<app>"` and `nodename = "homelab"` in
  `flake.nix`, and mount one subdirectory per data store (e.g.
  `@hostfolder@/postgres`).
- hostPath volumes ignore `fsGroup`: PRs that add one must instruct the user to
  create the host directories with the container UID's ownership before
  deployment. Do not encode host path creation in the NixOS config.

## Deployment

- ArgoCD has been retired. `kubernetes-cd.yaml` is the only deployer: on pushes
  touching `kubernetes/**` and on a weekly schedule it renders every app and
  runs `deploy.sh -y --no-render --no-delete --continue-on-error` (cascade
  order, rollout gating, never `--cold`, no pruning); the job fails when a
  rollout does not become ready.
- A merged PR is the deployment mechanism: do not `kubectl apply` or patch
  production workloads imperatively; the rendered manifest is authoritative.
- New apps must be added to the `applications` array in `render.sh` and
  rendered with a bare `./render.sh` (no argument).
- `./render.sh <app-name>` prints that app's manifest to stdout and writes
  nothing (e.g. `./render.sh harbor | kubectl apply -f -`, or
  `./render.sh harbor > manifests/harbor.yaml` before `deploy.sh --no-render`).
- `kubectl apply` does not prune: resources removed from a template, or apps
  removed from `render.sh`, must be deleted from the cluster explicitly.
- `deploy.sh` is the user's local cascaded redeploy: bootstrap, infra,
  prioritized apps by PriorityClass value, then everything else. Up to
  `--max-inflight` (4) rollouts run at once, each start gated on node
  CPU/memory, and a rollout whose pods stay broken fails after `--fail-fast`
  (120s). It talks to the API through one `kubectl proxy` because the
  kubeconfig's 1Password exec plugin costs ~1.3s per kubectl call; keep
  per-workload kubectl calls to a minimum. `--cold` scales workloads to 0
  first to recover from a restart storm. Agents must not run it without being
  asked, and must not edit it while the user has a run in progress.
- `render.sh` builds every app in one `nix build --json` call.
- `cascade.sh` is shared by `deploy.sh` and the `heywoodlh.nixos.k3s.cascade`
  options of `nixos/modules/k3s.nix` (set in `nixos/hosts/homelab.nix`):
  when the host shuts down or reboots (not on a plain k3s restart, which
  leaves containers running), `k3s-cascade.service` parks unprioritized
  workloads at 0 replicas (saved in the `heywoodlh.io/cascade-replicas`
  annotation); when k3s starts it waits for the dependencies (`cascade.sh
  deps`: 1Password Connect and operator, Tailscale operator, intel GPU plugin
  plus an advertised `gpu.intel.com/i915`, istiod and the Istio gateways) and
  restores them highest PriorityClass first. Never remove that annotation by
  hand unless the workload is already scaled back up.
- Prioritized workloads that need those dependencies (Plex, tdarr, Immich
  server and ML) carry the Deployment annotation `heywoodlh.io/cascade:
  always` so they are parked and restored after the dependencies too. Add it
  to any new workload that needs the GPU, Istio, or a fresh 1Password Secret.
- Parking waits for the parked pods to exit (`cascade.sh drain`), so
  stateful workloads (databases, caches, queues) set
  `terminationGracePeriodSeconds: 120` to flush before they are killed.
- Keep the dependency list in `cascade.sh` and
  `heywoodlh.nixos.k3s.cascade.dependencies` in `nixos/hosts/homelab.nix` in
  sync.
- After rendering, inspect local output. Generated manifests are not committed
  to `main`; never add `kubernetes/manifests/` to a commit.

## Published manifests site

- `kubernetes-cd.yaml` publishes every rendered manifest to
  <https://heywoodlh.io/kubernetes/>, a static site generated by
  `kubernetes/pages/site.py` and committed to the `heywoodlh/heywoodlh.io`
  repository under `kubernetes/` (GitHub Pages serves that repo at the custom
  domain).
- The site root shows the latest deployment; each published revision lives at
  `/kubernetes/<rev>/` and its manifests at
  `/kubernetes/<rev>/<app>.yaml`. Revisions accumulate, newest first, and the
  generator prunes everything past the newest 20.
- Publishing needs the `HEYWOODLH_IO_KEY` repository secret: the SSH private
  key of a deploy key on `heywoodlh/heywoodlh.io` with write access. Without it
  the publish step warns and skips; the cluster deploy is unaffected.
- A revision snapshot is only added when its rendered content differs, so a
  no-op weekly run pushes nothing.
- The search page accepts `?q=<terms>` for a shareable, pre-filtered view, e.g.
  `/kubernetes/?q=hostNetwork`.
- Selecting a file (`?file=<name>`) opens a detail pane built from facts the
  generator extracts with a small indentation scanner — objects, images, ports,
  environment, volumes, mounts, resources — so the site needs no YAML parser or
  network access.
- Each published manifest starts with a one-line comment naming the source
  revision: GitHub Pages builds the site with Jekyll, which treats a leading
  `---` as page front matter and would silently drop the first document.
- Preview locally with
  `python3 kubernetes/pages/site.py --manifests kubernetes/manifests --out /tmp/site/kubernetes --rev local --date "$(date -Iseconds)" --subject "local preview"`
  and then serve `/tmp/site`.
- Never add the generated site (or `manifests/`) to this repository; the
  generator writes only into the clone it is given.

## Image pulls

- Harbor is a pull-through cache: `harbor-proxy-cache.py` (run by a Job in
  `harbor.nix`) keeps public proxy projects `dockerhub`, `ghcr` and `quay`.
  homelab's containerd mirrors docker.io, ghcr.io and quay.io through
  `http://127.0.0.1:30002` (the Harbor NodePort) via
  `heywoodlh.nixos.k3s.registries`, falling back to upstream when Harbor is
  down. Other tailnet hosts can use `http://harbor.barn-banana.ts.net`.
- Keep image references unchanged (e.g. `docker.io/...`); the mirror rewrite
  adds the project prefix.

## Secrets

- Secrets are declaratively synchronized by the 1Password Kubernetes
  operator: templates define `OnePasswordItem` resources with
  `spec.itemPath: vaults/kubernetes/items/<item-id>`, and the operator
  materializes a `Secret` that pods reference via `secretKeyRef`.
- Never put credential values or 1Password item IDs in rendered manifests
  beyond the `OnePasswordItem` itself, and never in commit messages or PR
  prose.
- Do not rely on Helm-generated Secrets; if a chart generates them, replace
  with `OnePasswordItem` references or existing-secret values and assert no
  chart-generated `Secret` documents remain in the rendered output.
- Namespaced resources must carry an explicit `metadata.namespace` matching
  the app's declared namespace.

## Networking conventions

- Internal same-node traffic is plaintext HTTP; remote traffic goes over
  Tailscale. Tailscale exposure uses a Service annotated with
  `tailscale.com/expose: "true"` plus `tailscale.com/hostname` and
  `tailscale.com/tags`.
- Never add Istio or public networking unless explicitly requested. Plex is
  the exception that keeps TLS for port-forwarding.
- Do not force HTTPS redirects on endpoints the user expects to stay plain
  HTTP.

## Least privilege

- Every application declares its own `ServiceAccount`. Grant it only the RBAC
  it needs, and set `automountServiceAccountToken: false` when it never calls
  the API.
- Every application declares a `NetworkPolicy` that admits only the `tailscale`
  namespace (for the Tailnet hostname) and the `cloudflared` namespace. Gate on
  the container port, never the Service port, because kube-proxy rewrites the
  Service port before the policy sees the packet.
- Containers run as `1000:1000` wherever the image allows a non-root user:
  `securityContext` with `runAsNonRoot`, `runAsUser`/`runAsGroup`,
  `allowPrivilegeEscalation: false` and `seccompProfile: RuntimeDefault`. Match
  the hostPath ownership to it.
- General-purpose applications belong in the `default` namespace. A dedicated
  namespace is for an app that owns a datastore, secrets, or its own blast
  radius.

## Validation and submission

- Validate before pushing: `nix-instantiate --parse` on edited Nix files,
  `nix eval` of the affected app output, and `kubectl create --dry-run=client
  -f manifests/<app>.yaml` (use `create`, not `apply`, dry-run: server-side
  dry runs may be blocked by RBAC on custom resources).
- Run the lefthook pre-commit hooks (`check-dupe-inputs`, `gen-docs`,
  `gitleaks`); watch for `gen-docs` staging unrelated `docs/options.md`
  churn and restore + `--no-verify` amend if so.
- Do not build or cache the NixOS closure locally; GitHub Actions builds on
  the pull request.
- Submit changes as pull requests from the fork to
  `heywoodlh/nixos-configs` (base `main`). Work on a dedicated branch off the
  latest upstream `main`.
