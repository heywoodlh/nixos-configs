#!/usr/bin/env python3
import html
import json
import os
import threading
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.environ.get("MODSYNC_ROOT", "/data")
MODS_HOST = os.environ.get("MODSYNC_HOST", "mods.barn-banana.ts.net")
SFTP_PORT = os.environ.get("MODSYNC_SFTP_PORT", "2022")
SFTP_USER = os.environ.get("MODSYNC_USER", "mods")
HTTP_PORT = int(os.environ.get("PORT", "8080"))
CACHE_TTL = 20

_cache = {"at": 0.0, "games": []}
_lock = threading.Lock()


def read_text(path, limit=200000):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as handle:
            return handle.read(limit)
    except OSError:
        return ""


def human_size(num):
    step = 1024.0
    value = float(num)
    for unit in ("B", "KiB", "MiB", "GiB", "TiB"):
        if value < step:
            return f"{value:.0f} {unit}" if unit == "B" else f"{value:.1f} {unit}"
        value /= step
    return f"{value:.1f} PiB"


def scan_game(name):
    base = os.path.join(ROOT, name)
    files_root = os.path.join(base, "files")
    count = 0
    size = 0
    newest = 0.0
    for dirpath, _dirnames, filenames in os.walk(files_root):
        for filename in filenames:
            try:
                stat = os.stat(os.path.join(dirpath, filename))
            except OSError:
                continue
            count += 1
            size += stat.st_size
            newest = max(newest, stat.st_mtime)
    meta = {}
    raw_meta = read_text(os.path.join(base, "meta.json"))
    if raw_meta:
        try:
            meta = json.loads(raw_meta)
        except ValueError:
            meta = {}
    manifest = read_text(os.path.join(base, "manifest"))
    return {
        "game": name,
        "has_env": os.path.isfile(os.path.join(files_root, ".env")),
        "title": meta.get("title") or name.replace("-", " ").title(),
        "description": meta.get("description", ""),
        "updated": meta.get("updated") or (datetime.fromtimestamp(newest, timezone.utc).isoformat() if newest else ""),
        "files": count,
        "bytes": size,
        "manifest": [line.strip() for line in manifest.splitlines() if line.strip() and not line.strip().startswith("#")],
    }


def list_games():
    now = time.time()
    with _lock:
        if now - _cache["at"] < CACHE_TTL:
            return _cache["games"]
    games = []
    try:
        entries = sorted(os.scandir(ROOT), key=lambda entry: entry.name.lower())
    except OSError:
        entries = []
    for entry in entries:
        try:
            if not entry.is_dir() or entry.name.startswith("."):
                continue
        except OSError:
            continue
        games.append(scan_game(entry.name))
    with _lock:
        _cache["at"] = now
        _cache["games"] = games
    return games


CSS = """
:root { color-scheme: dark; }
* { box-sizing: border-box; }
body { margin: 0; padding: 2rem 1.25rem 4rem; background: #101318; color: #d7dce5;
  font: 15px/1.55 ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif; }
main { max-width: 62rem; margin: 0 auto; }
h1 { font-size: 1.9rem; margin: 0 0 .25rem; letter-spacing: -.02em; }
h2 { font-size: 1.15rem; margin: 2.4rem 0 .75rem; letter-spacing: -.01em; }
p, li { color: #aab3c2; }
a { color: #7fb4ff; }
code, pre { font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, monospace; }
code { background: #1b2029; border: 1px solid #262d38; border-radius: 4px; padding: .12rem .35rem; font-size: .87em; color: #e6ebf3; }
pre { background: #171b22; border: 1px solid #262d38; border-radius: 8px; padding: .9rem 1rem; overflow-x: auto; }
pre code { background: none; border: 0; padding: 0; }
.sub { color: #7c8798; margin: 0 0 1.6rem; }
.endpoint { display: flex; flex-wrap: wrap; gap: .5rem 1.6rem; background: #171b22; border: 1px solid #262d38;
  border-radius: 8px; padding: .85rem 1rem; margin-bottom: 1rem; }
.endpoint div { font-size: .9rem; }
.endpoint span { color: #7c8798; margin-right: .4rem; }
table { width: 100%; border-collapse: collapse; margin-top: .5rem; }
th, td { text-align: left; padding: .6rem .5rem; border-bottom: 1px solid #222833; vertical-align: top; }
th { font-size: .78rem; text-transform: uppercase; letter-spacing: .06em; color: #7c8798; font-weight: 600; }
td.cmd { width: 46%; }
.cmdline { display: flex; align-items: center; gap: .4rem; margin-bottom: .3rem; }
.cmdline code { flex: 1 1 auto; overflow-x: auto; white-space: nowrap; }
button { background: #222a36; color: #cfd6e2; border: 1px solid #303a48; border-radius: 4px;
  padding: .15rem .45rem; font-size: .75rem; cursor: pointer; }
button:hover { background: #2b3543; }
.dim { color: #6d7787; font-size: .85rem; }
details { background: #171b22; border: 1px solid #262d38; border-radius: 8px; padding: .7rem 1rem; margin-top: .75rem; }
summary { cursor: pointer; color: #aab3c2; font-weight: 600; }
details[open] summary { margin-bottom: .5rem; }
details h3 { font-size: .95rem; margin: 1.1rem 0 .4rem; color: #cfd6e2; }
.empty { border: 1px dashed #2c3542; border-radius: 8px; padding: 1.4rem; color: #7c8798; }
"""

JS = """
document.addEventListener("click", function (event) {
  var button = event.target.closest("button[data-copy]");
  if (!button) return;
  navigator.clipboard.writeText(button.dataset.copy).then(function () {
    var label = button.textContent;
    button.textContent = "Copied";
    setTimeout(function () { button.textContent = label; }, 1200);
  });
});
"""


def cmd_block(command):
    escaped = html.escape(command)
    return (
        '<div class="cmdline"><code>'
        + escaped
        + '</code><button data-copy="'
        + html.escape(command, quote=True)
        + '">copy</button></div>'
    )


def render_index(games):
    rows = []
    for game in games:
        name = game["game"]
        meta = []
        if game["files"]:
            meta.append(f'{game["files"]} file' + ("" if game["files"] == 1 else "s"))
            meta.append(human_size(game["bytes"]))
        if game["updated"]:
            meta.append(html.escape(game["updated"][:19].replace("T", " ") + " UTC"))
        if game["has_env"]:
            meta.append(".env synced")
        if game["description"]:
            meta.append(html.escape(game["description"]))
        rows.append(
            "<tr><td><strong>"
            + html.escape(game["title"])
            + "</strong><div class=\"dim\">"
            + html.escape(name)
            + "</div></td><td class=\"cmd\">"
            + cmd_block(f"cd /path/to/game && modsync pull {name}")
            + cmd_block(f"cd /path/to/game && modsync push {name}")
            + "</td><td class=\"dim\">"
            + "<br>".join(meta)
            + "</td></tr>"
        )
    if rows:
        table = (
            "<table><thead><tr><th>Game</th><th>Sync</th><th>Hub contents</th></tr></thead><tbody>"
            + "".join(rows)
            + "</tbody></table>"
        )
    else:
        table = (
            '<div class="empty">No games on the hub yet. Push one with '
            "<code>modsync push &lt;game&gt;</code> from a game directory.</div>"
        )

    adding = (
        "<p>Run these from the game directory. <code>modsync</code> only transfers files matched by the "
        "game's <code>.modsync</code> manifest, so game assets are never touched.</p>"
        "<pre><code>cd \"/mnt/ssd0/SteamLibrary/steamapps/common/Days Gone\"\n"
        "# first time only: writes .modsync with the default mod patterns\n"
        "modsync init days-gone\n"
        "# edit .modsync if the mods live somewhere unusual\n"
        "modsync push days-gone</code></pre>"
        "<p>The hub directory <code>days-gone</code> is created by the push and appears in the table above "
        "on the next load. Pull it anywhere with "
        "<code>modsync pull days-gone</code>; no local configuration is required.</p>"
        "<p>Manifest defaults, when <code>.modsync</code> is absent: <code>mods/</code>, <code>~mods/</code>, "
        "<code>Mods/</code>, <code>Content/Paks/~mods/</code>, plus root-level loader files "
        "(<code>*.asi</code>, <code>dinput8.dll</code>, <code>dsound.dll</code>, <code>winmm.dll</code>, "
        "<code>version.dll</code>, <code>dxgi.dll</code>, <code>d3d11.dll</code>, <code>xinput1_3.dll</code>, "
        "<code>bink2w64.dll</code>).</p>"
    )

    config = (
        "<details><summary>Configuration</summary>"
        "<h3>Client</h3>"
        "<p><code>modsync</code> is a wrapper around <code>rclone</code>. It needs no local config file; "
        "these environment variables override the defaults baked into the package:</p>"
        "<pre><code>MODSYNC_REMOTE_HOST=" + html.escape(MODS_HOST) + "\n"
        "MODSYNC_REMOTE_PORT=" + html.escape(SFTP_PORT) + "\n"
        "MODSYNC_REMOTE_USER=" + html.escape(SFTP_USER) + "\n"
        "MODSYNC_SSH_KEY=~/.ssh/id_ed25519   # first of id_ed25519/id_ecdsa/id_rsa is used by default</code></pre>"
        "<h3>Commands</h3>"
        "<pre><code>modsync list                          # games on the hub\n"
        "modsync pull &lt;game&gt; [--path DIR]      # hub -> local (no deletes by default)\n"
        "modsync push &lt;game&gt; [--path DIR]      # local -> hub (mirrors: removed mods are deleted on the hub)\n"
        "modsync status &lt;game&gt; [--path DIR]    # show changes and conflicts, transfer nothing\n"
        "modsync init &lt;game&gt; [--path DIR]      # write a starter .modsync manifest\n\n"
        "--path DIR     directory to work from (default: $PWD)\n"
        "--force        overwrite files that conflict instead of aborting\n"
        "--dry-run      show what would transfer\n"
        "--delete       pull: also delete local mod files missing from the hub\n"
        "--no-delete    push: never delete files on the hub</code></pre>"
        "<h3>Conflicts</h3>"
        "<p>A conflict is a path that exists on both sides with different content (size differs, or the same "
        "size with a modified time more than 2s apart and a different MD5). Conflicts are listed by path and "
        "abort the run with exit code 2 unless <code>--force</code> is given. Files present on only one side are "
        "not conflicts; they are normal adds or deletes.</p>"
        "<h3>Environment variables</h3>"
        "<p>A <code>.env</code> file in the game directory is synced with the mods: <code>push</code> uploads it and "
        "<code>pull</code> restores it, whether or not it is listed in the manifest. Put variables that should always "
        "be set for the game in it, one <code>KEY=value</code> per line.</p>"
        "<p>Source it from the game's Steam launch options (Steam runs them in the game directory, so the relative "
        "path works):</p>"
        '<pre><code>sh -c \'set -a; . ./.env; set +a; exec "$@"\' sh %command%</code></pre>'
        "<p><code>set -a</code> exports every variable in the file, and <code>%command%</code> must stay last so "
        "Steam still substitutes the launch command. The equivalent without a file is "
        "<code>KEY=value %command%</code>.</p>"
        "<h3>Hub layout</h3>"
        "<pre><code>/media/services_pool/mods/&lt;game&gt;/files/...   # mirrored mod files, paths relative to the game dir\n"
        "/media/services_pool/mods/&lt;game&gt;/manifest     # the filter rules used for that game\n"
        "/media/services_pool/mods/&lt;game&gt;/meta.json    # optional title/description/updated</code></pre>"
        "<h3>Server</h3>"
        "<p>One pod on <code>homelab</code> (hostPath, node-pinned): an SFTP endpoint served by "
        "<code>rclone serve sftp</code> and this read-only web view. Authorized keys come from "
        "<code>https://github.com/heywoodlh.keys</code> at container start; restart the deployment to pick up "
        "new keys. The host directory must be owned by <code>1000:1000</code>.</p>"
        "<pre><code>rclone lsf mods-sftp:/                                   # list games\n"
        "rclone copy --filter-from manifest mods-sftp:/&lt;game&gt;/files .   # raw pull\n"
        "rclone sync --filter-from manifest . mods-sftp:/&lt;game&gt;/files   # raw push</code></pre>"
        "</details>"
    )

    return (
        "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
        "<title>modsync</title>"
        "<link rel=\"alternate\" type=\"text/markdown\" href=\"/llms.txt\" title=\"modsync for agents\">"
        "<style>" + CSS + "</style></head><body><main>"
        "<h1>modsync</h1>"
        "<p class=\"sub\">Mod files synced between machines through one hub. Game files are never modified.</p>"
        "<div class=\"endpoint\">"
        "<div><span>sftp</span><code>" + html.escape(f"{SFTP_USER}@{MODS_HOST}:{SFTP_PORT}") + "</code></div>"
        "<div><span>games</span><code>" + str(len(games)) + "</code></div>"
        "<div><span>client</span><code>modsync push|pull &lt;game&gt;</code></div>"
        "</div>"
        "<h2>Games</h2>" + table
        + "<h2>Adding a game</h2>" + adding
        + "<h2>Reference</h2>" + config
        + "</main><script>" + JS + "</script></body></html>"
    )


def render_agent_doc(games):
    lines = [
        "# modsync",
        "",
        "Server that stores mod files for games and exposes them over SFTP so a `modsync` client can push or",
        "pull only the mod files of a game, never the game's own assets.",
        "",
        "## Endpoints",
        "",
        f"- SFTP: `{SFTP_USER}@{MODS_HOST}:{SFTP_PORT}` (key auth; any username is accepted if the key is authorized)",
        f"- HTTP (this server): port {HTTP_PORT}",
        "- `/` human page, `/llms.txt` and `/AGENTS.md` this document, `/games.json` machine index,",
        "  `/.well-known/modsync.json` same index, `/healthz` liveness",
        "",
        "## Layout on the hub",
        "",
        "```",
        "/<game>/files/...   mirrored mod files, paths relative to the game directory on the client",
        "/<game>/manifest    newline-separated rclone-style relative paths or globs, '#' comments allowed",
        "/<game>/meta.json   optional {\"title\", \"description\", \"updated\"}",
        "```",
        "",
        "A game exists on the hub exactly when its directory exists. There is no database.",
        "",
        "## Client contract",
        "",
        "The client (`modsync`, a Python wrapper around rclone) behaves as follows:",
        "",
        "1. The game directory is `$PWD` unless `--path DIR` is given.",
        "2. The filter comes from `<dir>/.modsync` when present, otherwise from the hub's `manifest`, otherwise",
        "   from the built-in defaults (`mods/`, `~mods/`, `Mods/`, `Content/Paks/~mods/`, and root-level loader",
        "   files such as `*.asi`, `dinput8.dll`, `dsound.dll`, `winmm.dll`, `version.dll`, `dxgi.dll`).",
        "   `.env` is always added to the filter, so it syncs even when the manifest does not mention it.",
        "3. `pull` copies hub -> local and never deletes unless `--delete`. `push` mirrors local -> hub and deletes",
        "   files on the hub that no longer exist locally unless `--no-delete`. `push` also uploads the manifest.",
        "4. Conflict = same relative path on both sides with different content (size differs, or equal size with",
        "   mtime more than 2s apart and different MD5). Conflicts abort with exit code 2 and are listed by path;",
        "   `--force` overwrites. One-sided paths are adds/deletes, not conflicts.",
        "5. Nothing outside the filter is read or written, so game binaries, saves and prefixes are untouched.",
        "",
        "## Commands",
        "",
        "```",
        "cd /path/to/game && modsync push <game>     # create or update the hub copy",
        "cd /path/to/game && modsync pull <game>     # restore the hub copy locally",
        "modsync status <game> [--path DIR]          # diff, no transfer",
        "modsync list                                # games on the hub",
        "```",
        "",
        "## Environment file",
        "",
        "A `.env` file in the game directory holds variables that must always be set for the game. It is synced",
        "with the mods (`push` uploads, `pull` restores) and does not need to be in the manifest. Source it from the",
        "game's Steam launch options, which run in the game directory:",
        "",
        "```",
        "sh -c 'set -a; . ./.env; set +a; exec \"$@\"' sh %command%",
        "```",
        "",
        "`set -a` exports every assignment in the file; `%command%` must remain last.",
        "",
        "## Machine index",
        "",
        "`GET /games.json` returns:",
        "",
        "```json",
        '{"host": "…", "port": "…", "user": "…", "games": [{"game": "days-gone", "title": "Days Gone",',
        ' "files": 12, "bytes": 123456, "updated": "2026-01-01T00:00:00+00:00", "manifest": ["mods/"]}]}',
        "```",
        "",
        "## Games currently on the hub",
        "",
    ]
    if games:
        for game in games:
            lines.append(f"- `{game['game']}` ({game['files']} files, {human_size(game['bytes'])})")
    else:
        lines.append("- none yet")
    lines.append("")
    return "\n".join(lines)


def games_payload(games):
    return {
        "host": MODS_HOST,
        "port": SFTP_PORT,
        "user": SFTP_USER,
        "games": games,
    }


class Handler(BaseHTTPRequestHandler):
    server_version = "modsync"
    protocol_version = "HTTP/1.1"

    def log_message(self, format, *args):
        print("%s - %s" % (self.address_string(), format % args), flush=True)

    def send_body(self, status, body, content_type, extra_headers=None):
        encoded = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(encoded)))
        self.send_header("Cache-Control", "no-store")
        for key, value in (extra_headers or {}).items():
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(encoded)

    def do_HEAD(self):
        self.do_GET()

    def do_GET(self):
        path = self.path.split("?", 1)[0].rstrip("/") or "/"
        games = list_games()
        if path in ("/", "/index.html"):
            self.send_body(
                200,
                render_index(games),
                "text/html; charset=utf-8",
                {"Link": '</llms.txt>; rel="alternate"; type="text/markdown"'},
            )
        elif path in ("/llms.txt", "/AGENTS.md", "/agents.md", "/.well-known/agents.md"):
            self.send_body(200, render_agent_doc(games), "text/plain; charset=utf-8")
        elif path in ("/games.json", "/.well-known/modsync.json"):
            self.send_body(200, json.dumps(games_payload(games), indent=2) + "\n", "application/json")
        elif path == "/healthz":
            self.send_body(200, "ok\n", "text/plain; charset=utf-8")
        else:
            self.send_body(404, "not found\n", "text/plain; charset=utf-8")


def main():
    os.makedirs(ROOT, exist_ok=True)
    server = ThreadingHTTPServer(("0.0.0.0", HTTP_PORT), Handler)
    print(f"modsync serving {ROOT} on :{HTTP_PORT}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
