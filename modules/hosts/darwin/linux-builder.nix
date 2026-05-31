{
  flake.modules.darwin.linux-builder = {pkgs, ...}: {
    nix.linux-builder = {
      enable = true;
      ephemeral = true;
      maxJobs = 1;

      supportedFeatures = [
        "kvm"
        "benchmark"
        "big-parallel"
      ];

      config = {
        virtualisation = {
          darwin-builder = {
            diskSize = 40 * 1024;
            memorySize = 10 * 1024;
          };
          cores = 8;
        };

        # 0 = let a single build use all vCPUs of the VM.
        nix.settings.cores = 0;
      };
    };

    environment.systemPackages = [
      (pkgs.writeShellApplication {
        name = "lbctl";
        text = builtins.readFile ./lbctl.sh;
      })
    ];
  };
}
