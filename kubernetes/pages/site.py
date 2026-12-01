#!/usr/bin/env python3
"""Build the static manifest browser published to heywoodlh.io/kubernetes/."""

import argparse
import html
import json
import os
import re
import shutil
import sys

DEFAULT_BASE = "/kubernetes/"
DEFAULT_KEEP = 20
REV_PATTERN = re.compile(r"[0-9A-Za-z._-]{3,64}")
RESERVED = {"main", "revs.json"}


def manifest_files(manifests_dir):
    names = sorted(
        name
        for name in os.listdir(manifests_dir)
        if name.endswith(".yaml") and os.path.isfile(os.path.join(manifests_dir, name))
    )
    if not names:
        raise SystemExit("no rendered manifests found in %s" % manifests_dir)
    files = []
    for name in names:
        path = os.path.join(manifests_dir, name)
        with open(path, encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        files.append(
            {
                "name": name,
                "size": human_size(os.path.getsize(path)),
                "kinds": sorted(set(re.findall(r"^kind:\s*(\S+)", text, re.M))),
                "facts": manifest_facts(text),
            }
        )
    return files


def human_size(size):
    for unit in ("B", "KB", "MB"):
        if size < 1024 or unit == "MB":
            return ("%d %s" % (size, unit)) if unit == "B" else ("%.1f %s" % (size, unit))
        size /= 1024.0
    return "%d B" % size


KEY_RE = re.compile(r"^(?P<lead> *)(?P<dash>- +)?(?P<key>[A-Za-z0-9_.\-/]+):(?P<value>.*)$")
VOLUME_SOURCES = {
    "hostPath": "hostPath",
    "emptyDir": "emptyDir",
    "configMap": "configMap",
    "secret": "secret",
    "persistentVolumeClaim": "pvc",
    "projected": "projected",
    "downwardAPI": "downwardAPI",
    "nfs": "nfs",
    "csi": "csi",
}


def clean(value):
    return value.strip().strip("\"'")


def manifest_facts(text):
    documents = []
    service_ports = []
    for doc in re.split(r"^---\s*$", text, flags=re.M):
        kind = re.search(r"^kind:\s*(\S+)", doc, re.M)
        if not kind:
            continue
        name = re.search(r"^  name:\s*(.+)$", doc, re.M)
        documents.append({"kind": kind.group(1), "name": clean(name.group(1)) if name else ""})
        if kind.group(1) == "Service":
            service_ports.extend(re.findall(r"^\s+-?\s*port:\s*(\d+)", doc, re.M))

    images, env, env_from, mounts, ports, resources = [], [], [], [], [], []
    hostnames, volumes = [], []
    replicas = None
    namespace = ""
    stack = []
    volume = None
    pending_mount = ""
    awaiting_mount_name = False
    env_block = None

    for raw in text.splitlines():
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        match = KEY_RE.match(line)
        if not match:
            continue
        indent = len(match.group("lead")) + len(match.group("dash") or "")
        key = match.group("key")
        value = clean(match.group("value"))
        while stack and stack[-1][0] >= indent:
            stack.pop()
        chain = [entry[1] for entry in stack]
        stack.append((indent, key))

        if key == "image" and value:
            images.append(value)
        elif key == "replicas" and value:
            replicas = value
        elif key in ("containerPort", "hostPort") and value:
            ports.append(("container " if key == "containerPort" else "host ") + value)
        elif key == "tailscale.com/hostname" and value:
            hostnames.append(value)
        elif key == "namespace" and value and not namespace:
            namespace = value
        elif key == "mountPath" and value:
            entry = {"name": pending_mount, "path": value}
            pending_mount = ""
            awaiting_mount_name = not entry["name"]
            mounts.append(entry)
        elif key == "name" and "volumeMounts" in chain and value:
            if awaiting_mount_name and mounts:
                mounts[-1]["name"] = value
                awaiting_mount_name = False
            else:
                pending_mount = value
        elif "volumes" in chain:
            in_source = any(entry[1] in VOLUME_SOURCES for entry in stack)
            if key == "name" and value:
                if in_source and volume is not None:
                    volume["source"] = value
                elif volume is None or indent <= volume["indent"]:
                    volume = {"name": value, "type": "", "source": "", "indent": indent}
                    volumes.append(volume)
            elif key in VOLUME_SOURCES and volume is not None:
                volume["type"] = VOLUME_SOURCES[key]
            elif key == "path" and volume is not None and volume["type"] == "hostPath":
                volume["source"] = value
            elif key == "claimName" and volume is not None:
                volume["source"] = value
        elif "envFrom" in chain and key in ("secretRef", "configMapRef"):
            env_from.append("secret" if key == "secretRef" else "configMap")
        elif "env" in chain:
            if key == "name" and value and chain and chain[-1] == "env":
                env_block = {"name": value, "from": ""}
                env.append(env_block)
            elif key in ("secretKeyRef", "configMapKeyRef") and env_block is not None:
                env_block["from"] = "secret" if key == "secretKeyRef" else "configMap"
        elif "resources" in chain and key in ("cpu", "memory") and value:
            scope = "limits" if "limits" in chain else ("requests" if "requests" in chain else "")
            if scope:
                entry = "%s %s: %s" % (scope, key, value)
                if entry not in resources:
                    resources.append(entry)

    return {
        "documents": documents,
        "images": unique(images),
        "env": [item["name"] + (" (from " + item["from"] + ")" if item["from"] else "") for item in env],
        "envFrom": unique(env_from),
        "volumes": [{"name": v["name"], "type": v["type"] or "volume", "source": v["source"]} for v in volumes],
        "mounts": mounts,
        "ports": unique(ports + ["service " + port for port in service_ports]),
        "resources": resources,
        "hostnames": unique(hostnames),
        "replicas": replicas,
        "namespace": namespace,
    }


def unique(values):
    return list(dict.fromkeys(value for value in values if value))


def load_revs(out_dir):
    path = os.path.join(out_dir, "revs.json")
    if not os.path.exists(path):
        return []
    try:
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return []
    revs = data.get("revs") if isinstance(data, dict) else data
    if not isinstance(revs, list):
        return []
    return [rev for rev in revs if isinstance(rev, dict) and REV_PATTERN.fullmatch(str(rev.get("rev", "")))]


def copy_manifests(manifests_dir, files, target_dir, rev):
    os.makedirs(target_dir, exist_ok=True)
    header = "# heywoodlh/nixos-configs kubernetes manifests at %s\n" % rev
    for file in files:
        with open(os.path.join(manifests_dir, file["name"]), encoding="utf-8") as handle:
            body = handle.read()
        with open(os.path.join(target_dir, file["name"]), "w", encoding="utf-8") as handle:
            handle.write(header + body)


STYLE = """
:root { color-scheme: dark; }
* { box-sizing: border-box; }
html { font-size: 100%; }
body { margin: 0; background: #2e3440; color: #cad1d8; font: 16px/1.4 monospace; }
.container { margin: 0 auto; max-width: 1100px; padding: 0 10px; width: 100%; }
a { color: #fff; text-decoration: none; cursor: pointer; }
a:link { text-decoration: underline; }
a:hover, a:active { color: #4c566a; }
h1, h2, h3 { font-family: monospace; color: #fff; font-weight: bold; line-height: 1.5; margin: 0 0 10px; }
h1 { font-size: 30px; }
h2 { font-size: 22px; }
h3 { font-size: 18px; }
p { margin: 12px 0; }
code, pre, input, select { font-family: monospace; }
.wrapper-masthead { margin-bottom: 30px; }
.masthead { padding: 20px 0; border-bottom: 1px solid #6c87ac; display: flex; flex-wrap: wrap; align-items: center; gap: 15px; }
.masthead a.site-avatar:link { text-decoration: none; }
.site-avatar img { display: block; width: 70px; height: 70px; border-radius: 5px; }
.site-info { flex: 1 1 260px; }
.site-name { margin: 0; font-family: "Helvetica Neue", Helvetica, Arial, sans-serif; font-weight: 300; font-size: 28px; letter-spacing: 1px; color: #4c566a; }
.site-name a { color: #4c566a; text-decoration: none; }
.site-name a:hover { color: #fff; }
.site-description { margin: 0; color: #adbdd2; font-size: 16px; }
.masthead nav { font-family: "Helvetica Neue", Helvetica, Arial, sans-serif; font-size: 18px; }
.masthead nav a { margin-left: 18px; color: #ebebeb; letter-spacing: 1px; text-decoration: none; font-weight: 300; }
.masthead nav a:hover { color: #4c566a; }
.masthead nav a.current { color: #8fbcbb; }
.meta { color: #adbdd2; font-style: italic; margin: 0 0 18px; }
.meta code { color: #fff; font-style: normal; }
.toolbar { display: flex; flex-wrap: wrap; gap: 10px; margin: 18px 0 10px; }
#search { flex: 1 1 420px; min-width: 0; padding: 10px 12px; font-size: 16px; color: #2e3440; background: #eceff4; border: 1px solid #6c87ac; border-radius: 4px; outline: none; }
#search:focus { border-color: #adbdd2; box-shadow: 0 0 0 2px #4c566a; }
#rev-picker { flex: 0 1 340px; min-width: 0; padding: 10px 12px; font-size: 14px; color: #2e3440; background: #eceff4; border: 1px solid #6c87ac; border-radius: 4px; }
.hint { color: #adbdd2; font-size: 13px; margin: 6px 0 14px; }
.layout { display: flex; gap: 22px; align-items: flex-start; }
.files { flex: 1 1 auto; min-width: 0; border-top: 1px solid #4c566a; }
.file { cursor: pointer; }
.file:hover { background: #353c4a; }
.file.selected { background: #3b4252; }
.file.selected a.name { color: #8fbcbb; }
#details { flex: 0 0 380px; position: sticky; top: 12px; background: #343b49; border: 1px solid #4c566a; border-radius: 6px; padding: 14px 16px; max-height: calc(100vh - 24px); overflow: auto; font-size: 13px; line-height: 1.45; }
#details[hidden] { display: none; }
#details h3 { font-size: 15px; margin: 0 0 2px; word-break: break-all; }
#details .sub { color: #adbdd2; font-size: 12px; margin-bottom: 6px; }
#details h4 { font-family: monospace; font-size: 11px; text-transform: uppercase; letter-spacing: 1px; color: #8fbcbb; margin: 14px 0 4px; }
#details ul { list-style: none; margin: 0; padding: 0; }
#details li { margin: 3px 0; word-break: break-word; }
#details .val { color: #d8dee9; }
#details .dim { color: #6c87ac; }
#details .chip { display: inline-block; background: #434c5e; border-radius: 3px; padding: 1px 6px; margin: 2px 4px 2px 0; font-size: 12px; }
#details .close { float: right; background: none; border: 0; color: #adbdd2; cursor: pointer; font-size: 18px; line-height: 1; padding: 0; }
#details .close:hover { color: #fff; }
#details a { color: #8fbcbb; }
.file { display: flex; align-items: baseline; gap: 12px; padding: 7px 2px; border-bottom: 1px solid #3b4252; }
.file a.name { flex: 1 1 auto; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.file .kinds { flex: 0 1 auto; min-width: 0; max-width: 48%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; text-align: right; color: #adbdd2; font-size: 12px; }
.file .size { flex: 0 0 auto; text-align: right; color: #4c566a; font-size: 12px; white-space: nowrap; }
.match { color: #8fbcbb; font-size: 12px; padding: 0 2px 6px 18px; border-bottom: 1px solid #3b4252; word-break: break-all; }
.match .ln { color: #4c566a; }
mark { background: #4c566a; color: #eceff4; padding: 0 1px; }
.empty { color: #adbdd2; padding: 18px 0; }
.revs h2 { margin-top: 36px; }
.revs ul { list-style: none; padding: 0; margin: 0; }
.revs li { margin: 6px 0; }
.revs .when { color: #adbdd2; font-size: 13px; }
.wrapper-footer { margin-top: 50px; border-top: 1px solid #ddd; border-bottom: 1px solid #ddd; background-color: #4c566a; }
footer { padding: 20px 0; text-align: center; font-size: 14px; }
footer a { margin: 0 8px; color: #ebebeb; text-decoration: none; }
footer a:hover { color: #2e3440; }
@media screen and (max-width: 640px) {
  .masthead { text-align: center; justify-content: center; }
  .masthead nav { width: 100%; }
  .masthead nav a { margin: 0 8px; }
  .site-name { font-size: 24px; }
  h1 { font-size: 24px; }
  .toolbar { flex-direction: column; }
  #search, #rev-picker { flex: 0 0 auto; width: 100%; }
  .layout { flex-direction: column; }
  #details { position: static; flex-basis: auto; width: 100%; order: -1; max-height: none; }
  .file { flex-wrap: wrap; }
  .file a.name { flex: 1 1 0; }
  .file .kinds { order: 3; flex: 1 0 100%; max-width: 100%; text-align: left; }
}
"""

SCRIPT = r"""
(function () {
  var data = window.__DATA__ || {};
  var files = data.files || [];
  var base = data.base || "";
  var revBase = data.revBase === undefined ? "" : data.revBase;
  var list = document.getElementById("files");
  var search = document.getElementById("search");
  var status = document.getElementById("status");
  var picker = document.getElementById("rev-picker");
  var loaded = {};
  var loweredCache = {};
  var prefetching = false;
  var selected = "";
  var details = document.getElementById("details");

  function escapeHtml(value) {
    return String(value).replace(/[&<>"]/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c];
    });
  }

  function fuzzy(needle, haystack) {
    if (!needle) return { score: 0 };
    var q = needle.toLowerCase();
    var h = haystack.toLowerCase();
    var score = 0;
    var idx = -1;
    for (var i = 0; i < q.length; i++) {
      var at = h.indexOf(q[i], idx + 1);
      if (at === -1) return null;
      score += at === idx + 1 ? 6 : 0;
      if (at === 0 || /[/_. -]/.test(h[at - 1])) score += 8;
      score -= Math.min(at - idx, 8);
      idx = at;
    }
    if (h.indexOf(q) !== -1) score += 25;
    return { score: score };
  }

  function terms(query) {
    return query.toLowerCase().split(/\s+/).filter(Boolean);
  }

  function nameScore(words, name) {
    var total = 0;
    for (var i = 0; i < words.length; i++) {
      var hit = fuzzy(words[i], name);
      if (!hit) return null;
      total += hit.score;
    }
    return total;
  }

  function lineMatch(words, lowered) {
    for (var i = 0; i < words.length; i++) {
      if (lowered.indexOf(words[i]) === -1) return false;
    }
    return true;
  }

  function highlight(text, query) {
    var words = terms(query).filter(function (word) {
      return text.toLowerCase().indexOf(word) !== -1;
    });
    if (!words.length) return escapeHtml(text);
    var pattern = new RegExp("(" + words.map(function (word) {
      return word.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    }).join("|") + ")", "gi");
    return text.split(pattern).map(function (part, index) {
      return index % 2 ? "<mark>" + escapeHtml(part) + "</mark>" : escapeHtml(part);
    }).join("");
  }

  function render() {
    var query = search.value.trim();
    var words = terms(query);
    var rows = [];
    files.forEach(function (file) {
      if (!query) {
        rows.push({ file: file, score: 0, lines: [] });
        return;
      }
      var score = nameScore(words, file.name);
      if (score !== null) {
        rows.push({ file: file, score: score + 1000, lines: [] });
        return;
      }
      var body = loaded[file.name];
      if (!body) return;
      var lowered = loweredCache[file.name] || (loweredCache[file.name] = body.toLowerCase());
      var lines = lowered.split("\n");
      var found = [];
      for (var i = 0; i < lines.length && found.length < 3; i++) {
        if (lineMatch(words, lines[i])) found.push(i);
      }
      if (!found.length) return;
      var original = body.split("\n");
      rows.push({
        file: file,
        score: 0,
        lines: found.map(function (index) {
          return { number: index + 1, text: original[index].slice(0, 220) };
        }),
      });
    });
    rows.sort(function (a, b) {
      return b.score - a.score || a.file.name.localeCompare(b.file.name);
    });
    if (!rows.length) {
      list.innerHTML = '<p class="empty">' + (query ? "no manifest matches &ldquo;" + escapeHtml(query) + "&rdquo;" : "no manifests") + "</p>";
    } else {
      list.innerHTML = rows.map(function (row) {
        var kinds = row.file.kinds || [];
        var shownKinds = kinds.slice(0, 3).join(" · ") + (kinds.length > 3 ? " +" + (kinds.length - 3) : "");
        var mark = row.file.name === selected ? " selected" : "";
        var head = '<div class="file' + mark + '" data-name="' + escapeHtml(row.file.name) + '"><a class="name" href="' + escapeHtml(base + row.file.name) + '">' +
          (query ? highlight(row.file.name, query) : escapeHtml(row.file.name)) + "</a>" +
          '<span class="kinds" title="' + escapeHtml(kinds.join(", ")) + '">' + escapeHtml(shownKinds) + "</span>" +
          '<span class="size">' + escapeHtml(row.file.size) + "</span></div>";
        return head + row.lines.map(function (line) {
          return '<div class="match"><span class="ln">' + line.number + ":</span> " + highlight(line.text, query) + "</div>";
        }).join("");
      }).join("");
    }
    var scope = prefetching ? "names, loading contents" : "names (fuzzy) and contents";
    status.innerHTML = files.length + " manifests &middot; " + rows.length + " matching &middot; searching " +
      scope + " &middot; click a file for deployment details";
  }

  function section(title, items) {
    if (!items.length) return "";
    return "<h4>" + title + "</h4><ul>" + items.map(function (item) {
      return "<li>" + item + "</li>";
    }).join("") + "</ul>";
  }

  function chips(title, values) {
    if (!values.length) return "";
    return "<h4>" + title + '</h4><div>' + values.map(function (value) {
      return '<span class="chip">' + escapeHtml(value) + "</span>";
    }).join("") + "</div>";
  }

  function renderDetails(file) {
    var facts = file.facts || {};
    var objects = facts.documents || [];
    var shownObjects = objects.slice(0, 16).map(function (doc) {
      return '<span class="dim">' + escapeHtml(doc.kind) + "</span> " + escapeHtml(doc.name || "");
    });
    if (objects.length > shownObjects.length) {
      shownObjects.push('<span class="dim">+' + (objects.length - shownObjects.length) + " more objects</span>");
    }
    var volumeItems = (facts.volumes || []).map(function (volume) {
      var detail = [volume.type, volume.source].filter(Boolean).join(" · ");
      return '<span class="val">' + escapeHtml(volume.name) + "</span>" + (detail ? ' <span class="dim">' + escapeHtml(detail) + "</span>" : "");
    });
    var mountItems = (facts.mounts || []).map(function (mount) {
      return '<span class="val">' + escapeHtml(mount.path) + "</span>" + (mount.name ? ' <span class="dim">from ' + escapeHtml(mount.name) + "</span>" : "");
    });
    var meta = [];
    if (facts.namespace) meta.push("namespace " + facts.namespace);
    if (facts.replicas) meta.push("replicas " + facts.replicas);
    meta.push(file.size);
    details.innerHTML =
      '<button class="close" type="button" title="close">×</button>' +
      "<h3>" + escapeHtml(file.name) + "</h3>" +
      '<div class="sub">' + escapeHtml(meta.join(" · ")) + "</div>" +
      '<div class="sub"><a class="raw" href="' + escapeHtml(base + file.name) + '">open raw yaml →</a></div>' +
      section("objects", shownObjects) +
      section("images", (facts.images || []).map(function (image) {
        return '<span class="val">' + escapeHtml(image) + "</span>";
      })) +
      chips("ports", facts.ports || []) +
      chips("environment", facts.env || []) +
      chips("tailnet", facts.hostnames || []) +
      section("volumes", volumeItems) +
      section("mounts", mountItems) +
      section("resources", (facts.resources || []).map(function (resource) {
        return '<span class="val">' + escapeHtml(resource) + "</span>";
      }));
    details.hidden = false;
  }

  function select(name) {
    var file = null;
    for (var i = 0; i < files.length; i++) {
      if (files[i].name === name) file = files[i];
    }
    if (!file) return;
    selected = name;
    var rows = list.querySelectorAll(".file");
    for (var j = 0; j < rows.length; j++) {
      rows[j].classList.toggle("selected", rows[j].getAttribute("data-name") === name);
    }
    renderDetails(file);
    var url = new URL(window.location.href);
    url.searchParams.set("file", name);
    history.replaceState(null, "", url);
    if (window.innerWidth <= 900) details.scrollIntoView({ block: "start" });
  }

  function clearSelection() {
    selected = "";
    details.hidden = true;
    details.innerHTML = "";
    var rows = list.querySelectorAll(".file");
    for (var i = 0; i < rows.length; i++) rows[i].classList.remove("selected");
    var url = new URL(window.location.href);
    url.searchParams.delete("file");
    history.replaceState(null, "", url);
  }

  list.addEventListener("click", function (event) {
    if (event.target.closest("a")) return;
    var row = event.target.closest(".file");
    if (row) select(row.getAttribute("data-name"));
  });

  details.addEventListener("click", function (event) {
    if (event.target.classList.contains("close")) clearSelection();
  });

  function prefetch() {
    if (prefetching) return;
    prefetching = true;
    var queue = files.slice();
    var active = 0;
    function pump() {
      while (active < 6 && queue.length) {
        var file = queue.shift();
        active++;
        fetch(base + file.name)
          .then(function (response) { return response.ok ? response.text() : ""; })
          .then(function (text) { loaded[file.name] = text; })
          .catch(function () {})
          .finally(function () {
            active--;
            pump();
          });
      }
      if (!queue.length && active === 0) {
        prefetching = false;
        render();
      }
    }
    pump();
  }

  var timer = null;
  search.addEventListener("input", function () {
    clearTimeout(timer);
    timer = setTimeout(render, 60);
    prefetch();
  });
  search.addEventListener("keydown", function (event) {
    if (event.key === "Escape") {
      search.value = "";
      render();
      clearSelection();
    }
  });
  if (picker) {
    picker.addEventListener("change", function () {
      window.location.href = revBase + picker.value + "/";
    });
  }
  var params = new URLSearchParams(window.location.search);
  var initial = params.get("q");
  if (initial) search.value = initial;
  render();
  if (params.get("file")) select(params.get("file"));
  prefetch();
})();
"""


def render_page(*, rev_label, rev_entry, files, revs, base, rev_base, is_root):
    options = ['<option value=""%s>main (latest)</option>' % (" selected" if is_root else "")]
    for rev in revs:
        selected = " selected" if rev["rev"] == rev_entry["rev"] and not is_root else ""
        label = "%s · %s" % (rev["rev"], (rev.get("date") or "")[:10])
        options.append(
            '<option value="%s"%s>%s</option>'
            % (html.escape(rev["rev"]), selected, html.escape(label))
        )
    items = []
    for rev in revs:
        when = "%s · %s" % ((rev.get("date") or "")[:10], rev.get("subject") or "")
        if rev["rev"] == rev_entry["rev"] and is_root:
            when += " · currently published"
        items.append(
            '<li><a href="%s%s/">%s</a> <span class="when">%s</span></li>'
            % (
                html.escape(rev_base),
                html.escape(rev["rev"]),
                html.escape(rev["rev"]),
                html.escape(when),
            )
        )
    meta = '<p class="meta">published revision <code>%s</code> · %s · %s</p>' % (
        html.escape(rev_label),
        html.escape((rev_entry.get("date") or "")[:10]),
        html.escape(rev_entry.get("subject") or ""),
    )
    payload = json.dumps({"files": files, "base": base, "revBase": rev_base}, separators=(",", ":"))
    payload = payload.replace("</", "<\\/")
    return (
        "<!DOCTYPE html>\n"
        '<html lang="en">\n<head>\n'
        '<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        "<title>kubernetes manifests – %s – @heywoodlh</title>\n"
        '<meta name="darkreader-lock">\n'
        "<style>%s</style>\n</head>\n<body>\n"
        '<div class="wrapper-masthead"><div class="container">'
        '<header class="masthead">'
        '<a href="https://heywoodlh.io/" class="site-avatar">'
        '<img src="https://avatars.githubusercontent.com/u/18178614?v=4" alt="@heywoodlh"></a>'
        '<div class="site-info">'
        '<h1 class="site-name"><a href="https://heywoodlh.io/">@heywoodlh</a></h1>'
        '<p class="site-description">kubernetes manifests</p></div>'
        "%s"
        "</header></div></div>\n"
        '<div class="container" role="main">\n'
        "<h1>rendered kubernetes manifests</h1>\n"
        "%s\n"
        '<div class="toolbar">'
        '<input id="search" type="search" autocomplete="off" spellcheck="false" '
        'placeholder="fuzzy search manifests… (name or contents)">'
        '<select id="rev-picker" aria-label="revision">%s</select>'
        "</div>\n"
        '<p class="hint" id="status"></p>\n'
        '<div class="layout">'
        '<div class="files" id="files"></div>'
        '<aside id="details" hidden></aside>'
        "</div>\n"
        '<section class="revs"><h2>revisions</h2><ul>%s</ul></section>\n'
        "</div>\n"
        '<div class="wrapper-footer"><div class="container"><footer>'
        '<a href="https://heywoodlh.io/">heywoodlh.io</a>'
        '<a href="https://github.com/heywoodlh">github</a>'
        '<a href="https://mastodon.social/@heywoodlh">mastodon</a>'
        "</footer></div></div>\n"
        "<script>window.__DATA__=%s;</script>\n"
        "<script>%s</script>\n"
        "</body>\n</html>\n"
    ) % (
        html.escape(rev_label),
        STYLE,
        (
            '<nav><a href="https://heywoodlh.io/">home</a>'
            '<a href="https://heywoodlh.io/stack">stack</a>'
            '<a class="current" href="%(home)s">k8s</a>'
            '<a href="https://heywoodlh.io/reading-list">reading</a>'
            '<a href="https://heywoodlh.io/contact">contact</a></nav>'
        )
        % {"home": html.escape(rev_base or "./")},
        meta,
        "".join(options),
        "".join(items),
        payload,
        SCRIPT,
    )


def write_page(path, content):
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(content)


def rev_files(entry):
    files = entry.get("files") or []
    return [
        {"name": file, "size": "", "kinds": []} if isinstance(file, str) else file
        for file in files
    ]


def publish_snapshot(manifests_dir, files, target_dir, rev):
    if os.path.isdir(target_dir):
        shutil.rmtree(target_dir)
    copy_manifests(manifests_dir, files, target_dir, rev)
    return target_dir


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifests", required=True, help="directory of rendered manifests")
    parser.add_argument("--out", required=True, help="site root (normally <repo>/kubernetes)")
    parser.add_argument("--rev", required=True, help="short revision used in the URL")
    parser.add_argument("--rev-full", default="")
    parser.add_argument("--date", default="")
    parser.add_argument("--subject", default="")
    parser.add_argument("--base", default=DEFAULT_BASE)
    parser.add_argument("--keep", type=int, default=DEFAULT_KEEP)
    args = parser.parse_args(argv)

    rev = args.rev.strip()
    if not REV_PATTERN.fullmatch(rev) or rev in RESERVED:
        raise SystemExit("invalid revision name: %r" % rev)
    if not args.base.endswith("/"):
        raise SystemExit("--base must end with '/'")

    files = manifest_files(args.manifests)
    os.makedirs(args.out, exist_ok=True)

    entry = {
        "rev": rev,
        "revFull": args.rev_full or rev,
        "date": args.date,
        "subject": args.subject,
        "files": files,
    }
    revs = [old for old in load_revs(args.out) if old["rev"] != rev]
    revs.insert(0, entry)
    revs = revs[: max(args.keep, 1)]

    rev_dir = publish_snapshot(args.manifests, files, os.path.join(args.out, rev), rev)
    write_page(
        os.path.join(rev_dir, "index.html"),
        render_page(rev_label=rev, rev_entry=entry, files=files, revs=revs, base="", rev_base="../", is_root=False),
    )

    main_dir = publish_snapshot(args.manifests, files, os.path.join(args.out, "main"), rev)
    write_page(
        os.path.join(main_dir, "index.html"),
        render_page(
            rev_label="main (%s)" % rev, rev_entry=entry, files=files, revs=revs, base="", rev_base="../", is_root=False
        ),
    )

    for old in revs:
        old_dir = os.path.join(args.out, old["rev"])
        if not os.path.isdir(old_dir) or old["rev"] == rev:
            continue
        write_page(
            os.path.join(old_dir, "index.html"),
            render_page(
                rev_label=old["rev"],
                rev_entry=old,
                files=rev_files(old),
                revs=revs,
                base="",
                rev_base="../",
                is_root=False,
            ),
        )

    wanted = {file["name"] for file in files}
    for name in os.listdir(args.out):
        path = os.path.join(args.out, name)
        if name.endswith(".yaml") and name not in wanted and os.path.isfile(path):
            os.remove(path)
    write_page(
        os.path.join(args.out, "index.html"),
        render_page(
            rev_label="main (%s)" % rev,
            rev_entry=entry,
            files=files,
            revs=revs,
            base="main/",
            rev_base="",
            is_root=True,
        ),
    )
    write_page(
        os.path.join(args.out, "revs.json"),
        json.dumps({"revs": revs}, indent=2, sort_keys=True) + "\n",
    )

    keep = {old["rev"] for old in revs} | {"main"}
    for name in os.listdir(args.out):
        path = os.path.join(args.out, name)
        if os.path.isdir(path) and name not in keep and REV_PATTERN.fullmatch(name):
            shutil.rmtree(path)

    print("published %d manifests for %s (%d revisions kept)" % (len(files), rev, len(revs)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
