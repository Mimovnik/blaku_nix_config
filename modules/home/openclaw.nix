{inputs, ...}: {
  flake.modules.homeManager.openclaw = {
    config,
    lib,
    ...
  }: let
    personalAgentDocuments = "${config.home.homeDirectory}/code/personal-agent/documents";
    openclawWorkspace = "${config.home.homeDirectory}/.openclaw/workspace";
  in {
    options.programs.openclaw.linkPersonalAgentDocuments = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Link private personal-agent documents into the OpenClaw workspace.";
    };

    imports = [
      inputs.nix-openclaw.homeManagerModules.openclaw
    ];

    config = {
      nixpkgs.overlays = [
        inputs.nix-openclaw.overlays.default
      ];

      sops.secrets.openclaw_gateway_token = {};

      programs.openclaw = {
        enable = true;
        installApp = false;

        config = {
          agents.defaults = {
            model = "openai-codex/gpt-5.5";
            models."openai-codex/gpt-5.5" = {};
          };

          gateway = {
            mode = "local";
            auth = {
              mode = "token";
              token = {
                source = "env";
                provider = "default";
                id = "OPENCLAW_GATEWAY_TOKEN";
              };
            };
          };
        };

        environment.OPENCLAW_GATEWAY_TOKEN = config.sops.secrets.openclaw_gateway_token.path;

        bundledPlugins = {
          goplaces.enable = false;
        };

        reloadScript.enable = true;

        instances.default = {
          enable = true;
          logPath = "${config.home.homeDirectory}/.openclaw/openclaw-gateway.log";
        };
      };

      home.activation.openclawPersonalAgentDocuments = lib.mkIf config.programs.openclaw.linkPersonalAgentDocuments (
        lib.hm.dag.entryAfter ["openclawDirs"] ''
          src=${lib.escapeShellArg personalAgentDocuments}
          dst=${lib.escapeShellArg openclawWorkspace}

          if [ ! -d "$src" ]; then
            echo "personal-agent documents not found at $src, skipping" >&2
            exit 0
          fi

          run mkdir -p "$dst"

          for src_file in "$src"/*.md; do
            [ -e "$src_file" ] || continue
            name=$(basename "$src_file")
            target="$dst/$name"
            if [ -L "$target" ] || [ ! -e "$target" ]; then
              run ln -sfn "$src_file" "$target"
            else
              echo "Refusing to overwrite existing OpenClaw workspace file: $target" >&2
              exit 1
            fi
          done
        ''
      );
    };
  };
}
