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
            }
        )
    return files


def human_size(size):
    for unit in ("B", "KB", "MB"):
        if size < 1024 or unit == "MB":
            return ("%d %s" % (size, unit)) if unit == "B" else ("%.1f %s" % (size, unit))
        size /= 1024.0
    return "%d B" % size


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
.meta { color: #adbdd2; font-style: italic; margin: 0 0 18px; }
.meta code { color: #fff; font-style: normal; }
.toolbar { display: flex; flex-wrap: wrap; gap: 10px; margin: 18px 0 10px; }
#search { flex: 1 1 420px; min-width: 0; padding: 10px 12px; font-size: 16px; color: #2e3440; background: #eceff4; border: 1px solid #6c87ac; border-radius: 4px; outline: none; }
#search:focus { border-color: #adbdd2; box-shadow: 0 0 0 2px #4c566a; }
#rev-picker { flex: 0 1 340px; min-width: 0; padding: 10px 12px; font-size: 14px; color: #2e3440; background: #eceff4; border: 1px solid #6c87ac; border-radius: 4px; }
.hint { color: #adbdd2; font-size: 13px; margin: 6px 0 14px; }
.files { border-top: 1px solid #4c566a; }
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
  .file { flex-wrap: wrap; }
  .file a.name { flex: 1 1 0; }
  .file .kinds { order: 3; flex: 1 0 100%; max-width: 100%; text-align: left; }
}
"""

SCRIPT = r"""
(function () {
  var data = window.__DATA__ || {};
  var files = data.files || [];
  var revs = data.revs || [];
  var base = data.base || "";
  var revBase = data.revBase === undefined ? "" : data.revBase;
  var list = document.getElementById("files");
  var search = document.getElementById("search");
  var status = document.getElementById("status");
  var picker = document.getElementById("rev-picker");
  var loaded = {};
  var loweredCache = {};
  var prefetching = false;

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
        var head = '<div class="file"><a class="name" href="' + escapeHtml(base + row.file.name) + '">' +
          (query ? highlight(row.file.name, query) : escapeHtml(row.file.name)) + "</a>" +
          '<span class="kinds" title="' + escapeHtml(kinds.join(", ")) + '">' + escapeHtml(shownKinds) + "</span>" +
          '<span class="size">' + escapeHtml(row.file.size) + "</span></div>";
        return head + row.lines.map(function (line) {
          return '<div class="match"><span class="ln">' + line.number + ":</span> " + highlight(line.text, query) + "</div>";
        }).join("");
      }).join("");
    }
    var scope = prefetching ? "names, loading contents" : "names (fuzzy) and contents";
    status.innerHTML = files.length + " manifests &middot; " + rows.length + " matching &middot; searching " + scope;
  }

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
    }
  });
  if (picker) {
    picker.addEventListener("change", function () {
      window.location.href = revBase + picker.value + "/";
    });
  }
  var initial = new URLSearchParams(window.location.search).get("q");
  if (initial) search.value = initial;
  render();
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
    payload = json.dumps(
        {"files": files, "revs": revs, "base": base, "revBase": rev_base}, separators=(",", ":")
    )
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
        '<nav><a href="https://heywoodlh.io/">home</a>'
        '<a href="https://heywoodlh.io/stack">stack</a>'
        '<a href="https://github.com/heywoodlh/nixos-configs">source</a></nav>'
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
        '<div class="files" id="files"></div>\n'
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
