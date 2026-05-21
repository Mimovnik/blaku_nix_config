{inputs, ...}: {
  flake.modules.homeManager.openclaw = {
    config,
    lib,
    pkgs,
    ...
  }: let
    personalAgentDocuments = "${config.home.homeDirectory}/code/personal-agent/documents";
    personalAgentCronJobs = "${config.home.homeDirectory}/code/personal-agent/cron/jobs.json";
    openclawWorkspace = "${config.home.homeDirectory}/.openclaw/workspace";
    openclawCronJobs = "${config.home.homeDirectory}/.openclaw/cron/jobs.json";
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
      sops.secrets.openai_api_key = {};

      programs.openclaw = {
        enable = true;
        installApp = false;

        config = {
          agents.defaults = {
            model = "openai-codex/gpt-5.5";
            models."openai-codex/gpt-5.5" = {};

            memorySearch = {
              enabled = true;
              provider = "openai";
              model = "text-embedding-3-small";
              remote.apiKey = {
                source = "env";
                provider = "default";
                id = "OPENAI_API_KEY";
              };
            };

            heartbeat = {
              every = "2h";
              activeHours = {
                start = "07:00";
                end = "22:00";
                timezone = "Europe/Warsaw";
              };
              # Tasks themselves live in HEARTBEAT.md (workspace).
              # These three fields are the *fallback* destination for tasks that don't specify their own.
              # Keep heartbeat away from #general; routine alerts belong in #calendar.
              to = "1504973943918821406";
              target = "discord";
              accountId = "default";
            };
          };

          commitments = {
            enabled = true;
            maxPerDay = 3;
          };

          plugins.entries."memory-core".config.dreaming = {
            enabled = true;
            timezone = "Europe/Warsaw";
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
        environment.OPENAI_API_KEY = config.sops.secrets.openai_api_key.path;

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

      home.activation.openclawPersonalCronJobs = lib.mkIf config.programs.openclaw.linkPersonalAgentDocuments (
        lib.hm.dag.entryAfter ["openclawPersonalAgentDocuments"] ''
          src=${lib.escapeShellArg personalAgentCronJobs}
          dst=${lib.escapeShellArg openclawCronJobs}

          if [ ! -f "$src" ]; then
            echo "personal-agent cron jobs not found at $src, skipping" >&2
            exit 0
          fi

          run mkdir -p "$(dirname "$dst")"

          ${pkgs.python3}/bin/python3 - "$src" "$dst" <<'PY'
          import json
          import os
          import stat
          import sys

          src, dst = sys.argv[1], sys.argv[2]

          with open(src, "r", encoding="utf-8") as handle:
              desired = json.load(handle)

          if os.path.exists(dst):
              with open(dst, "r", encoding="utf-8") as handle:
                  current = json.load(handle)
          else:
              current = {"version": 1, "jobs": []}

          desired_jobs = desired.get("jobs", [])
          current_jobs = current.get("jobs", [])
          current_by_id = {
              job.get("id"): job
              for job in current_jobs
              if isinstance(job, dict) and isinstance(job.get("id"), str)
          }
          desired_ids = {
              job.get("id")
              for job in desired_jobs
              if isinstance(job, dict) and isinstance(job.get("id"), str)
          }

          merged_jobs = []
          for desired_job in desired_jobs:
              if not isinstance(desired_job, dict):
                  continue
              job_id = desired_job.get("id")
              if not isinstance(job_id, str):
                  continue

              current_job = current_by_id.get(job_id)
              merged = dict(desired_job)
              if isinstance(current_job, dict):
                  old_schedule = current_job.get("schedule")
                  old_state = current_job.get("state")
                  next_state = dict(old_state) if isinstance(old_state, dict) else {}
                  if old_schedule != desired_job.get("schedule"):
                      next_state.pop("nextRunAtMs", None)
                  merged["createdAtMs"] = current_job.get("createdAtMs", merged.get("createdAtMs"))
                  merged["updatedAtMs"] = current_job.get("updatedAtMs", merged.get("updatedAtMs"))
                  merged["state"] = next_state
              merged_jobs.append(merged)

          for current_job in current_jobs:
              if not isinstance(current_job, dict):
                  continue
              job_id = current_job.get("id")
              if isinstance(job_id, str) and job_id not in desired_ids:
                  merged_jobs.append(current_job)

          next_store = {
              "version": current.get("version", desired.get("version", 1)),
              "jobs": merged_jobs,
          }

          tmp = dst + ".tmp"
          with open(tmp, "w", encoding="utf-8") as handle:
              json.dump(next_store, handle, indent=2, sort_keys=False)
              handle.write("\n")
          os.chmod(tmp, stat.S_IRUSR | stat.S_IWUSR)
          os.replace(tmp, dst)
          PY
        ''
      );
    };
  };
}
