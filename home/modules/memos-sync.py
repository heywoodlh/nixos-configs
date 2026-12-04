import argparse
import json
import re
import sys
import urllib.request
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--local-url", required=True)
args = parser.parse_args()

cfg = Path.home() / ".config" / "memos"
remote = (cfg / "url").read_text().strip() if (cfg / "url").is_file() else "http://memos.barn-banana.ts.net"
local = args.local_url.rstrip("/")
marker_re = re.compile(r"memos-sync:(\S+)")


def read(name: str) -> str:
    path = cfg / name
    return path.read_text().strip() if path.is_file() else ""


def api(url: str, path: str, token: str = "", body: dict | None = None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(f"{url}{path}", data=data, method="POST" if data else "GET")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    if data is not None:
        req.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(req, timeout=8) as res:
        return json.loads(res.read().decode())


token = read("local-token")
if not token:
    print("memos-sync: no local token; run memos-setup for the local instance", file=sys.stderr)
    sys.exit(0)

try:
    remote_memos = api(remote, "/api/memos?pageSize=200").get("memos", [])
    local_memos = api(local, "/api/memos?pageSize=200", token).get("memos", [])
except Exception as err:
    print(f"memos-sync: {err}", file=sys.stderr)
    sys.exit(0)

present = set()
for memo in local_memos:
    present.update(marker_re.findall(memo.get("content", "")))

added = 0
for memo in remote_memos:
    name = memo.get("name", "")
    content = memo.get("content", "")
    if not name or memo.get("visibility") != "PUBLIC" or name in present or "memos-sync:" in content:
        continue
    body = {
        "content": f"{content}\n\n<!-- memos-sync:{name} -->",
        "visibility": "PUBLIC",
    }
    try:
        api(local, "/api/memos", token, body)
        added += 1
    except Exception as err:
        print(f"memos-sync: failed to mirror {name}: {err}", file=sys.stderr)

print(f"memos-sync: mirrored {added} memo(s)")
