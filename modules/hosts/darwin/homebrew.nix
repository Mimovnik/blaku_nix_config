{
  inputs,
  ...
}:
{
  flake.modules.darwin.base =
    { config, ... }:
    {
      imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

      nix-homebrew = {
        enable = true;
        user = config.host.user.name;
      };

      homebrew = {
        enable = true;
        taps = [ "steipete/tap" ];
        casks = [
          "discord"
          "kitty"
          "signal"
          "steam"
          "visual-studio-code"
          "yaak"
          "brave-browser"
          "ticktick"
          "antigravity"
          "firefox"
          "tailscale-app"
          "steipete/tap/codexbar"
          "qgis"
          "flutter"
          "claude"
          "stats"
          "termius"
          "wispr-flow"
          "codex"
        ];
        masApps = {
          Xcode = 497799835;
        };
        onActivation.cleanup = "zap";
        onActivation.extraFlags = [ "--verbose" ];
      };
    };
}
