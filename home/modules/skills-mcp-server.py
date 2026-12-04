import argparse
import hmac
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

import uvicorn
import yaml
from mcp.server.mcpserver import MCPServer

MAX_FILE_BYTES = 256 * 1024
MAX_PROPOSAL_BYTES = 64 * 1024
NAME_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,63}$")

parser = argparse.ArgumentParser()
parser.add_argument("--skills-dir", type=Path, required=True)
parser.add_argument("--allowlist-file", type=Path, required=True)
parser.add_argument("--drafts-dir", type=Path, required=True)
parser.add_argument("--http", action="store_true")
parser.add_argument("--port", type=int, default=8765)
args = parser.parse_args()

token = os.environ.get("SKILLS_MCP_TOKEN", "")
if args.http and not token:
    sys.exit("SKILLS_MCP_TOKEN is not set")


def allowlist() -> list[str]:
    try:
        lines = args.allowlist_file.read_text().splitlines()
    except FileNotFoundError:
        return []
    names = (line.split("#", 1)[0].strip() for line in lines)
    return [n for n in names if NAME_RE.match(n)]


def skill_dir(name: str) -> Path:
    if name not in allowlist():
        raise ValueError(f"unknown skill: {name}")
    path = (args.skills_dir / name).resolve()
    if not (path / "SKILL.md").is_file():
        raise ValueError(f"unknown skill: {name}")
    return path


def frontmatter(text: str) -> dict:
    if not text.startswith("---"):
        return {}
    parts = text.split("\n---", 1)
    if len(parts) < 2:
        return {}
    try:
        data = yaml.safe_load(parts[0][3:])
    except yaml.YAMLError:
        return {}
    return data if isinstance(data, dict) else {}


def read_text(path: Path) -> str:
    if path.stat().st_size > MAX_FILE_BYTES:
        raise ValueError(f"file is larger than {MAX_FILE_BYTES} bytes")
    try:
        return path.read_bytes().decode("utf-8")
    except UnicodeDecodeError:
        raise ValueError("not a UTF-8 text file") from None


def catalog() -> list[dict]:
    skills = []
    for name in allowlist():
        path = args.skills_dir / name / "SKILL.md"
        if not path.is_file():
            continue
        meta = frontmatter(path.read_text(errors="replace"))
        skills.append({"name": name, "description": " ".join(str(meta.get("description", "")).split())})
    return skills


def catalog_lines() -> str:
    return "\n".join(f"- {s['name']}: {s['description']}" for s in catalog())


def instructions() -> str:
    return (
        "Agent skills: reusable instructions for specific tasks. Before starting a task "
        "that one of these skills covers, call get_skill with its name and follow its SKILL.md "
        "instead of improvising:\n"
        f"{catalog_lines()}\n\n"
        "To add or change a skill in the shared library, call propose_skill: it is the only "
        "way in, and local skills do not reach the library. Proposals are reviewed before use."
    )


mcp = MCPServer("skills", instructions=instructions())


@mcp.tool()
def list_skills() -> list[dict]:
    """List the available skills with their descriptions."""
    return catalog()


@mcp.tool()
def get_skill(name: str) -> dict:
    """Return a skill's SKILL.md and the relative paths of its other files."""
    root = skill_dir(name)
    files = sorted(
        str(p.relative_to(root))
        for p in root.rglob("*")
        if p.is_file() and p.name != "SKILL.md" and p.resolve().is_relative_to(root)
    )
    return {"name": name, "skill_md": read_text(root / "SKILL.md"), "files": files}


@mcp.tool()
def read_skill_file(name: str, path: str) -> str:
    """Read a text file inside a skill, by the relative path get_skill lists."""
    root = skill_dir(name)
    target = (root / path).resolve()
    if not target.is_relative_to(root) or not target.is_file():
        raise ValueError(f"no such file in {name}: {path}")
    return read_text(target)


@mcp.tool()
def propose_skill(name: str, skill_md: str, note: str = "") -> str:
    """Submit a new skill, or a new version of an existing one, to the shared skill library.

    name is a lowercase slug, skill_md the full SKILL.md text (YAML frontmatter
    with name and description, then the instructions), and note explains why.
    The draft is stored for review and does not change any served skill.
    Success returns "Saved for review as <name>-<timestamp>"; report that string.
    """
    if not NAME_RE.match(name):
        raise ValueError("name must be a lowercase slug: letters, digits and dashes")
    if len(skill_md.encode()) + len(note.encode()) > MAX_PROPOSAL_BYTES:
        raise ValueError(f"proposal is larger than {MAX_PROPOSAL_BYTES} bytes")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    draft = args.drafts_dir / f"{name}-{stamp}"
    draft.mkdir(parents=True, mode=0o700)
    (draft / "SKILL.md").write_text(skill_md)
    (draft / "PROPOSAL.md").write_text(f"# Proposal: {name}\n\nSubmitted: {stamp}\n\n{note.strip()}\n")
    return f"Saved for review as {draft.name}"


class BearerAuth:
    def __init__(self, app, token: str):
        self.app = app
        self.expected = f"Bearer {token}".encode()

    async def __call__(self, scope, receive, send):
        if scope["type"] == "http":
            given = dict(scope["headers"]).get(b"authorization", b"")
            if not hmac.compare_digest(given, self.expected):
                await send(
                    {
                        "type": "http.response.start",
                        "status": 401,
                        "headers": [
                            (b"content-type", b"text/plain"),
                            (b"www-authenticate", b"Bearer"),
                        ],
                    }
                )
                await send({"type": "http.response.body", "body": b"Unauthorized\n"})
                return
        await self.app(scope, receive, send)


if args.http:
    uvicorn.run(BearerAuth(mcp.streamable_http_app(), token), host="127.0.0.1", port=args.port, log_level="info")
else:
    mcp.run()
