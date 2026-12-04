{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
with lib.types; let
  cfg = config.heywoodlh.home.skills-mcp;
  xdg = config.xdg;
  python = pkgs.python3.withPackages (ps: [
    ps.mcp
    ps.pyyaml
    ps.uvicorn
  ]);
  server = pkgs.writeShellScript "skills-mcp" ''
    export SKILLS_MCP_TOKEN="$(${pkgs.coreutils}/bin/cat "${cfg.tokenFile}")"
    exec ${python}/bin/python -I ${./skills-mcp-server.py} \
      --skills-dir "${cfg.skillsDir}" \
      --allowlist-file "${cfg.allowlistFile}" \
      --drafts-dir "${cfg.draftsDir}" \
      --port ${toString cfg.port}
  '';
in {
  options.heywoodlh.home.skills-mcp = {
    enable = mkOption {
      default = false;
      description = ''
        Run an MCP server that serves an allowlisted set of agent skills and
        accepts proposed new skills for review.
      '';
      type = bool;
    };
    port = mkOption {
      default = 8765;
      description = ''
        Loopback port of the Streamable HTTP endpoint (`/mcp`).
      '';
      type = port;
    };
    skillsDir = mkOption {
      default = "${config.home.homeDirectory}/.local/share/skills";
      defaultText = literalExpression ''"''${config.home.homeDirectory}/.local/share/skills"'';
      description = ''
        Directory with one `<name>/SKILL.md` directory per skill.
      '';
      type = str;
    };
    allowlistFile = mkOption {
      default = "${xdg.configHome}/skills-mcp/shared-skills.txt";
      defaultText = literalExpression ''"''${config.xdg.configHome}/skills-mcp/shared-skills.txt"'';
      description = ''
        File naming the skills to serve, one per line, with `#` comments.
      '';
      type = str;
    };
    draftsDir = mkOption {
      default = "${xdg.stateHome}/skills-mcp/drafts";
      defaultText = literalExpression ''"''${config.xdg.stateHome}/skills-mcp/drafts"'';
      description = ''
        Directory where `propose_skill` stores proposed skills for review.
      '';
      type = str;
    };
    tokenFile = mkOption {
      default = "${xdg.configHome}/skills-mcp/token";
      defaultText = literalExpression ''"''${config.xdg.configHome}/skills-mcp/token"'';
      description = ''
        File holding the bearer token clients must send. Generated on activation.
      '';
      type = str;
    };
  };

  config = mkIf cfg.enable {
    home.activation.skills-mcp = ''
      ${pkgs.coreutils}/bin/mkdir -p "${cfg.skillsDir}" "$(${pkgs.coreutils}/bin/dirname "${cfg.allowlistFile}")" "${cfg.draftsDir}" "$(${pkgs.coreutils}/bin/dirname "${cfg.tokenFile}")"
      ${pkgs.coreutils}/bin/touch "${cfg.allowlistFile}"
      if [[ ! -s "${cfg.tokenFile}" ]]
      then
        (
          umask 077
          ${pkgs.openssl}/bin/openssl rand -hex 32 > "${cfg.tokenFile}"
        )
      fi
      ${pkgs.coreutils}/bin/chmod 600 "${cfg.tokenFile}"
    '';

    systemd.user.services.skills-mcp = mkIf pkgs.stdenv.hostPlatform.isLinux {
      Unit = {
        Description = "Agent skills MCP server";
        After = ["network.target"];
      };
      Install.WantedBy = ["default.target"];
      Service = {
        ExecStart = "${server}";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    launchd.agents.skills-mcp = mkIf pkgs.stdenv.hostPlatform.isDarwin {
      enable = true;
      config = {
        ProgramArguments = ["${server}"];
        RunAtLoad = true;
        KeepAlive = true;
      };
    };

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
