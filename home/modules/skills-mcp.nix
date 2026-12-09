{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.home.skills-mcp;
  memos = (config.heywoodlh.home.llm or {}).memos or {};
  homeDir = config.home.homeDirectory;
  tokenFile = "${homeDir}/.config/memos/token";
  localTokenFile = "${homeDir}/.config/memos/local-token";
  memosEnable = memos.enable or false;
  localUrl =
    if memosEnable
    then "http://${memos.address or "127.0.0.1"}:${toString (memos.port or 5230)}"
    else "";
  remoteUrl =
    if removeSuffix "/" cfg.memosUrl == removeSuffix "/" localUrl
    then ""
    else cfg.memosUrl;
  serverPy = pkgs.writeText "skills-mcp-server.py" ''
    import argparse
    import hmac
    import json
    import os
    import re
    import sys
    import urllib.request
    from pathlib import Path

    import uvicorn
    import yaml
    from mcp.server.mcpserver import MCPServer

    MAX_MEMO_BYTES = 256 * 1024
    NAME_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,63}$")

    parser = argparse.ArgumentParser()
    parser.add_argument("--remote-url", default="")
    parser.add_argument("--remote-token-file", type=Path, required=True)
    parser.add_argument("--local-url", default="")
    parser.add_argument("--local-token-file", type=Path, default=None)
    parser.add_argument("--http", action="store_true")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()

    token = os.environ.get("SKILLS_MCP_TOKEN", "")
    if args.http and not token:
        sys.exit("SKILLS_MCP_TOKEN is not set")


    def read_token(path: Path | None) -> str:
        if path is None:
            return ""
        try:
            return path.read_text().strip()
        except FileNotFoundError:
            return ""


    def endpoints() -> list[tuple[str, str]]:
        out = []
        if args.remote_url:
            out.append((args.remote_url.rstrip("/"), read_token(args.remote_token_file)))
        if args.local_url:
            out.append((args.local_url.rstrip("/"), read_token(args.local_token_file)))
        return out


    def api(url: str, token: str, path: str, method: str = "GET", body: dict | None = None):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(f"{url}{path}", data=data, method=method)
        if token:
            req.add_header("Authorization", f"Bearer {token}")
        if data is not None:
            req.add_header("Content-Type", "application/json")
        with urllib.request.urlopen(req, timeout=8) as res:
            return json.loads(res.read().decode())


    def memos(url: str, token: str) -> list[dict]:
        page = api(url, token, "/api/memos?pageSize=200")
        return page.get("memos", [])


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


    def strip_tags(text: str) -> str:
        return "\n".join(line for line in text.splitlines() if line.strip() not in ("#skill", "#skill-proposal")).strip()


    def skill_memos() -> list[dict]:
        seen = {}
        for url, token in endpoints():
            try:
                found = memos(url, token)
            except Exception:
                continue
            for memo in found:
                if "skill" not in (memo.get("tags") or []):
                    continue
                name = str(frontmatter(memo.get("content", "")).get("name", "")).strip()
                if name and name not in seen:
                    seen[name] = memo
        return list(seen.values())


    def catalog() -> list[dict]:
        skills = []
        for memo in skill_memos():
            meta = frontmatter(memo.get("content", ""))
            name = str(meta.get("name", "")).strip()
            if not NAME_RE.match(name):
                continue
            skills.append({"name": name, "description": " ".join(str(meta.get("description", "")).split())})
        return skills


    def get_skill_memo(name: str) -> dict:
        for memo in skill_memos():
            if str(frontmatter(memo.get("content", "")).get("name", "")).strip() == name:
                return memo
        raise ValueError(f"unknown skill: {name}")


    def instructions() -> str:
        lines = "\n".join(f"- {s['name']}: {s['description']}" for s in catalog())
        return (
            "Agent skills: reusable instructions for specific tasks. Before starting a task "
            "that one of these skills covers, call get_skill with its name and follow its SKILL.md "
            "instead of improvising:\n"
            f"{lines}\n\n"
            "To add or change a skill in the shared library, call propose_skill: it is the only "
            "way in. Proposals are stored as Memos tagged #skill-proposal and are reviewed before use. "
            "Skills live in Memos, not in local files."
        )


    mcp = MCPServer("skills", instructions=instructions())


    @mcp.tool()
    def list_skills() -> list[dict]:
        """List the available skills with their descriptions."""
        return catalog()


    @mcp.tool()
    def get_skill(name: str) -> dict:
        """Return a skill's SKILL.md text from Memos."""
        memo = get_skill_memo(name)
        return {"name": name, "skill_md": strip_tags(memo.get("content", ""))}


    @mcp.tool()
    def propose_skill(name: str, skill_md: str, note: str = "") -> str:
        """Submit a new skill, or a new version of an existing one, to the shared skill library.

        name is a lowercase slug, skill_md the full SKILL.md text (YAML frontmatter
        with name and description, then the instructions), and note explains why.
        The proposal is written to Memos, tagged #skill-proposal, and served only
        after review. Success returns "Proposed skill <name>"; report that string.
        """
        if not NAME_RE.match(name):
            raise ValueError("name must be a lowercase slug: letters, digits and dashes")
        if len(skill_md.encode()) > MAX_MEMO_BYTES:
            raise ValueError(f"proposal is larger than {MAX_MEMO_BYTES} bytes")
        content = skill_md.strip() + f"\n\nProposal: {note.strip()}\n\n#skill-proposal"
        stored = 0
        for url, token in endpoints():
            if not token:
                continue
            try:
                api(url, token, "/api/memos", "POST", {"content": content, "visibility": "PUBLIC"})
                stored += 1
            except Exception as err:
                print(f"[skills-mcp] failed to store proposal at {url}: {err}", file=sys.stderr)
        if stored == 0:
            raise ValueError("could not store the proposal in Memos")
        return f"Proposed skill {name}"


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
                            "headers": [(b"content-type", b"text/plain"), (b"www-authenticate", b"Bearer")],
                        }
                    )
                    await send({"type": "http.response.body", "body": b"Unauthorized\n"})
                    return
            await self.app(scope, receive, send)


    if args.http:
        uvicorn.run(BearerAuth(mcp.streamable_http_app(), token), host="127.0.0.1", port=args.port, log_level="info")
    else:
        mcp.run()
  '';
  python = pkgs.python3.withPackages (ps: [
    ps.mcp
    ps.pyyaml
    ps.uvicorn
  ]);
  server = pkgs.writeShellScript "skills-mcp" ''
    exec ${python}/bin/python -I ${serverPy} \
      --remote-url "${remoteUrl}" \
      --remote-token-file "${tokenFile}" \
      --local-url "${localUrl}" \
      --local-token-file "${localTokenFile}"
  '';
in {
  options.heywoodlh.home.skills-mcp = {
    enable = mkOption {
      default = false;
      description = ''
        Serve agent skills from Memos as a stdio MCP server and accept proposed
        new skills for review.
      '';
      type = bool;
    };
    memosUrl = mkOption {
      default = localUrl;
      description = ''
        Memos instance used as the shared skill library. Defaults to the local
        instance; set this to a remote instance to read remote skills first and
        keep the local instance as a fallback.
      '';
      type = str;
    };
    context = mkOption {
      default = optionalString cfg.enable ''
        Shared skills live in Memos as public memos tagged `#skill`. The
        `skills` MCP server (`get_skill`, `list_skills`) serves them from
        Memos, with the local instance as a fallback. To save a reusable
        procedure, call `propose_skill`; it writes a `#skill-proposal` memo to
        both Memos instances and I approve it by changing the tag.
      '';
      description = ''
        Agent instructions describing the shared skill library.
      '';
      readOnly = true;
      type = str;
    };
  };

  config = mkIf cfg.enable {
    programs.opencode.settings.mcp = mkIf config.programs.opencode.enable {
      skills = {
        type = "local";
        command = ["${server}"];
        enabled = true;
      };
    };

    programs.t3code.userSettings.mcpServers = mkIf config.heywoodlh.home.t3.enable {
      skills = {
        command = "${server}";
        args = [];
      };
    };
  };
}
