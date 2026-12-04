{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.home.skills-mcp;
  skillsRoot = "${config.home.homeDirectory}/opt/skills";
  python = pkgs.python3.withPackages (ps: [
    ps.mcp
    ps.pyyaml
    ps.uvicorn
  ]);
  server = pkgs.writeShellScript "skills-mcp" ''
    exec ${python}/bin/python -I ${./skills-mcp-server.py} \
      --skills-dir "${cfg.skillsDir}" \
      --allowlist-file "${cfg.allowlistFile}" \
      --drafts-dir "${cfg.draftsDir}"
  '';
in {
  options.heywoodlh.home.skills-mcp = {
    enable = mkOption {
      default = false;
      description = ''
        Expose an allowlisted set of agent skills as a stdio MCP server and
        accept proposed new skills for review.
      '';
      type = bool;
    };
    skillsDir = mkOption {
      default = "${skillsRoot}/library";
      defaultText = literalExpression ''"''${config.home.homeDirectory}/opt/skills/library"'';
      description = ''
        Directory with one `<name>/SKILL.md` directory per skill. Lives under
        `~/opt`, which Syncthing shares across hosts.
      '';
      type = str;
    };
    allowlistFile = mkOption {
      default = "${skillsRoot}/shared-skills.txt";
      defaultText = literalExpression ''"''${config.home.homeDirectory}/opt/skills/shared-skills.txt"'';
      description = ''
        File naming the skills to serve, one per line, with `#` comments.
      '';
      type = str;
    };
    draftsDir = mkOption {
      default = "${skillsRoot}/drafts";
      defaultText = literalExpression ''"''${config.home.homeDirectory}/opt/skills/drafts"'';
      description = ''
        Directory where `propose_skill` stores proposed skills for review.
      '';
      type = str;
    };
  };

  config = mkIf cfg.enable {
    home.activation.skills-mcp = ''
      ${pkgs.coreutils}/bin/mkdir -p "${cfg.skillsDir}" "$(${pkgs.coreutils}/bin/dirname "${cfg.allowlistFile}")" "${cfg.draftsDir}"
      ${pkgs.coreutils}/bin/touch "${cfg.allowlistFile}"
    '';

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
