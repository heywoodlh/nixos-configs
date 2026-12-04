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
  python = pkgs.python3.withPackages (ps: [
    ps.mcp
    ps.pyyaml
    ps.uvicorn
  ]);
  server = pkgs.writeShellScript "skills-mcp" ''
    exec ${python}/bin/python -I ${./skills-mcp-server.py} \
      --remote-url "${cfg.memosUrl}" \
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
      default = "http://memos.barn-banana.ts.net";
      description = ''
        Memos instance used as the shared skill library.
      '';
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
