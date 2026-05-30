{
  flake.modules.homeManager.fish = {
    lib,
    pkgs,
    host,
    ...
  }: let
    homeDir =
      if (host.isDarwin or false)
      then "/Users/${host.user.name}"
      else "/home/${host.user.name}";
    nixConfigDir = "${homeDir}/.config/nix";

    # Custom packages that pin an upstream version/hash and therefore can't be
    # bumped by `nix flake update`. They are refreshed by `nrup` via nix-update.
    # Add new flake package attrs here as they appear.
    customPackages = ["oh-my-pi"];

    # The `nh` switch command for this host (used by the `nrs` function below).
    nrsCmd =
      if (host.isDarwin or false)
      then "nh darwin switch ${nixConfigDir}#${host.name}"
      else "nh os switch ${nixConfigDir}#${host.name}";

    darwinAliases = {
      nrb = "sudo darwin-rebuild --rollback";
      openclaw-restart = "launchctl kickstart -k gui/(id -u)/com.steipete.openclaw.gateway";
    };

    nixosAliases = {
      nrb = "sudo nixos-rebuild --rollback";
    };
  in {
    programs.fish = {
      enable = true;

      shellAliases =
        lib.optionalAttrs (host.isDarwin or false) darwinAliases
        // lib.optionalAttrs (host.isNixOS or false) nixosAliases;

      interactiveShellInit = ''
        set -g fish_color_autosuggestion 555

        if set -q SSH_CONNECTION; and not set -q ZELLIJ
          zellij attach --create ssh
        end
      '';

      functions = {
        # Rebuild + switch. Ask for the sudo password up front (and keep the
        # credential alive during the build) so the long build/download doesn't
        # block waiting for a password at activation time. NH_SHOW_ACTIVATION_LOGS
        # restores the activation output (setting up users, etc.) that nh hides.
        nrs.body = ''
          sudo -v; or return $status
          fish -c 'while sudo -n -v 2>/dev/null; sleep 50; end' &
          set -l keepalive $last_pid
          NH_SHOW_ACTIVATION_LOGS=1 ${nrsCmd} $argv
          set -l rc $status
          kill $keepalive 2>/dev/null
          return $rc
        '';
        # Update everything: pinned custom packages (via nix-update) + flake inputs.
        nrup.body = ''
          pushd ${nixConfigDir}
          for pkg in ${lib.concatStringsSep " " customPackages}
            echo "==> nix-update $pkg"
            command nix-update --flake --version=stable $pkg
          end
          echo "==> nix flake update"
          command nix flake update
          popd
        '';
        back.body = "nohup $argv >/dev/null 2>&1 &";
        stay.body = ''
          if test -f /tmp/.stay_sleep
              echo "Already active. Run 'unstay' first."
              return 1
          end
          set mins $argv[1]
          if test -z "$mins"
              set mins 2
          end
          if not string match -qr '^-?\d+$' -- $mins
              echo "Usage: stay [N]   N = minutes (>=1), 0 = off now, -1 = never"
              return 1
          end
          set sleep_val (pmset -g | awk '/^ sleep / {print $2}')
          set disp_val (pmset -g | awk '/displaysleep/ {print $2}')
          echo "$sleep_val $disp_val" > /tmp/.stay_sleep

          if test "$mins" = "-1"
              sudo pmset -b sleep 0 disablesleep 1 displaysleep 0
              echo "Awake. Display: never sleeps."
          else if test "$mins" = "0"
              sudo pmset -b sleep 0 disablesleep 1 displaysleep 1
              pmset displaysleepnow
              echo "Awake. Display: off now."
          else
              sudo pmset -b sleep 0 disablesleep 1 displaysleep $mins
              echo "Awake. Display sleeps after $mins min."
          end
          echo "Saved sleep=$sleep_val displaysleep=$disp_val. Run 'unstay' to restore."
        '';
        unstay.body = ''
          if test -f /tmp/.stay_sleep
              read sleep_val disp_val < /tmp/.stay_sleep
              sudo pmset -b sleep $sleep_val disablesleep 0 displaysleep $disp_val
              rm /tmp/.stay_sleep
              echo "Restored sleep=$sleep_val displaysleep=$disp_val"
          else
              echo "No saved state. Forcing defaults (sleep=1 disablesleep=0 displaysleep=2)."
              sudo pmset -b sleep 1 disablesleep 0 displaysleep 2
          end
        '';
        nix.body = ''
          if test "$argv[1]" = "develop"
            if test (count $argv) -ge 2; and not string match -q -- '-*' $argv[2]
              command nix develop $argv[2] -c (status fish-path) $argv[3..]
            else
              command nix develop -c (status fish-path) $argv[2..]
            end
          else
            command nix $argv
          end
        '';
      };

      shellAbbrs = {
        ls = "eza";
        ll = "eza -l";
        la = "eza -la";
        lt = "eza --tree";
        nfi = "nix flake init -t ~/.config/nix#default";
        cs = "claude --model claude-sonnet-4-6 --dangerously-skip-permissions";
        csr = "claude --model claude-sonnet-4-6 --dangerously-skip-permissions --resume";
        co = "claude --model claude-opus-4-8 --dangerously-skip-permissions";
        cor = "claude --model claude-opus-4-8 --dangerously-skip-permissions --resume";
        cx = "codex --model gpt-5.5 --sandbox danger-full-access --ask-for-approval never";
        cxr = "codex resume --last --model gpt-5.5 --sandbox danger-full-access --ask-for-approval never";
        nd = "nix develop";
      };

      plugins = [
        {
          name = "z";
          src = pkgs.fishPlugins.z.src;
        }
        {
          name = "plugin-git";
          src = pkgs.fishPlugins.plugin-git.src;
        }
      ];
    };

    programs.zellij = {
      enable = true;
      settings = {
        default_shell = "fish";
      };
    };

    home.packages = with pkgs; [eza];

    home.sessionVariables = {
      VISUAL = "nvim";
      ANTHROPIC_DEFAULT_SONNET_MODEL = "claude-sonnet-4-6";
      ANTHROPIC_DEFAULT_OPUS_MODEL = "claude-opus-4-8";
    };
  };
}
