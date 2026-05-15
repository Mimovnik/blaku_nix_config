{inputs, ...}: {
  flake.modules.homeManager.sops = {
    pkgs,
    config,
    lib,
    ...
  }: {
    imports = [
      inputs.sops-nix.homeManagerModules.sops
    ];

    home.packages = with pkgs; [
      sops
      age
      ssh-to-age
    ];

    sops = {
      age.sshKeyPaths = ["${config.home.homeDirectory}/.ssh/id_ed25519"];
      defaultSopsFile = ../../secrets/secrets.yaml;
    };

    home.sessionVariables.SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    home.activation.sopsAgeKey = lib.hm.dag.entryAfter ["writeBoundary"] ''
      key_file="$HOME/.config/sops/age/keys.txt"
      ssh_key="$HOME/.ssh/id_ed25519"

      if [ ! -f "$key_file" ] && [ -f "$ssh_key" ]; then
        run mkdir -p "$(dirname "$key_file")"
        run ${pkgs.ssh-to-age}/bin/ssh-to-age -private-key -i "$ssh_key" -o "$key_file"
        run chmod 600 "$key_file"
      fi
    '';
  };
}
