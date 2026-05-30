{...}: {
  flake.modules.homeManager.claudeConfig = {
    config,
    lib,
    pkgs,
    ...
  }: let
    settings = {
      model = "claude-opus-4-8";
      effortLevel = "medium";
      skipDangerousModePermissionPrompt = true;
      cleanupConfirmation = false;
      permissions = {
        allow = [
          "Bash(cat *)"
          "Bash(ls *)"
          "Bash(echo *)"
          "Bash(curl *)"
          "Bash(grep *)"
          "Bash(rg *)"
          "Bash(find *)"
          "Bash(head *)"
          "Bash(tail *)"
          "Bash(wc *)"
          "Bash(which *)"
          "Bash(pwd)"
          "Bash(env)"
          "Bash(git status)"
          "Bash(git log *)"
          "Bash(git diff *)"
          "Bash(git branch *)"
        ];
      };
      remoteControlAtStartup = true;
      extraKnownMarketplaces = {
        "anthropic-agent-skills" = {
          source = {
            source = "github";
            repo = "anthropics/skills";
          };
        };
      };
      enabledPlugins = {
        "example-skills@anthropic-agent-skills" = true;
      };
      statusLine = {
        type = "command";
        command = "~/.claude/statusline.sh";
        padding = 1;
      };
    };
    settingsFile = pkgs.writeText "claude-settings.json" (builtins.toJSON settings);
  in {
    # Copy (not symlink) so settings.json stays writable at runtime. This lets
    # in-session commands like `/effort` and `/model` persist their changes.
    # Each rebuild resets the file back to the declared values above.
    home.activation.claudeSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
      $DRY_RUN_CMD rm -f "${config.home.homeDirectory}/.claude/settings.json"
      $DRY_RUN_CMD install -Dm644 ${settingsFile} "${config.home.homeDirectory}/.claude/settings.json"
    '';
  };
}
