import base64
import json
import os
import sys
import time
import urllib.error
import urllib.request

API = "http://harbor-chart-core/api/v2.0"
AUTH = "Basic " + base64.b64encode(("admin:" + os.environ["HARBOR_ADMIN_PASSWORD"]).encode()).decode()
UPSTREAMS = [
    {"name": "dockerhub", "type": "docker-hub", "url": "https://hub.docker.com", "credentials": ("DOCKERHUB_USERNAME", "DOCKERHUB_TOKEN")},
    {"name": "ghcr", "type": "github-ghcr", "url": "https://ghcr.io"},
    {"name": "quay", "type": "docker-registry", "url": "https://quay.io"},
]


def call(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(
        API + path,
        data=data,
        method=method,
        headers={"Authorization": AUTH, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as err:
        return err.code, err.read().decode(errors="replace")


def require(status, what, body=None, ok=(200, 201)):
    if status not in ok:
        sys.exit("%s failed with HTTP %s: %s" % (what, status, body))


def find_registry(name):
    status, found = call("GET", "/registries?q=name%3D" + name)
    require(status, "listing registries")
    return next((r for r in found or [] if r["name"] == name), None)


def wait_for_core():
    for _ in range(90):
        try:
            if call("GET", "/health")[0] == 200:
                return
        except OSError:
            pass
        time.sleep(10)
    sys.exit("harbor core did not become healthy")


def ensure(upstream):
    name = upstream["name"]
    user, secret = (os.environ[k] for k in upstream["credentials"]) if "credentials" in upstream else (None, None)
    existing = find_registry(name)
    if existing and existing.get("type") != upstream["type"]:
        require(call("DELETE", "/registries/%d" % existing["id"])[0], "deleting registry " + name)
        existing = None
    if existing:
        update = {"name": name, "url": upstream["url"], "insecure": False}
        if user:
            update.update({"credential_type": "basic", "access_key": user, "access_secret": secret})
        require(call("PUT", "/registries/%d" % existing["id"], update)[0], "updating registry " + name)
        registry_id = existing["id"]
    else:
        create = {"name": name, "type": upstream["type"], "url": upstream["url"], "insecure": False}
        if user:
            create["credential"] = {"type": "basic", "access_key": user, "access_secret": secret}
        require(call("POST", "/registries", create)[0], "creating registry " + name)
        registry_id = find_registry(name)["id"]

    status, projects = call("GET", "/projects?name=" + name + "&page_size=100")
    require(status, "listing projects", projects)
    project = next((p for p in projects or [] if p.get("name") == name), None)
    if project:
        if project.get("registry_id") != registry_id:
            update = {"project_name": name, "registry_id": registry_id, "metadata": {"public": "true"}, "storage_limit": -1}
            require(call("PUT", "/projects/" + name, update)[0], "updating project " + name)
            print("updated proxy cache project %s -> %s" % (name, upstream["url"]))
        else:
            print("proxy cache project %s -> %s already exists" % (name, upstream["url"]))
    else:
        project = {"project_name": name, "registry_id": registry_id, "metadata": {"public": "true"}, "storage_limit": -1}
        status, body = call("POST", "/projects", project)
        require(status, "creating project " + name, body)
        print("created proxy cache project %s -> %s" % (name, upstream["url"]))


wait_for_core()
for upstream in UPSTREAMS:
    ensure(upstream)
