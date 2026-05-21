# oh-my-pi (omp) — terminal AI coding agent.
# Distributed only as a prebuilt standalone binary via GitHub Releases.
# Update with:  nix-update --flake --version=stable oh-my-pi
let
  mkOhMyPi = pkgs:
    pkgs.stdenvNoCC.mkDerivation rec {
      pname = "oh-my-pi";
      version = "15.1.8";

      src = pkgs.fetchurl {
        url = "https://github.com/can1357/oh-my-pi/releases/download/v${version}/omp-darwin-arm64";
        hash = "sha256-mktfV6S9loxYT1AHO9rCyo7kwtuJ9A1KE90R+mFb35g=";
      };

      dontUnpack = true;
      # The release is a Bun --compile binary (JS payload appended after the
      # Mach-O image). Stripping/re-signing would corrupt it, so keep it as-is.
      dontFixup = true;

      installPhase = ''
        runHook preInstall
        install -Dm755 $src $out/bin/omp
        runHook postInstall
      '';

      meta = {
        description = "AI coding agent for the terminal (oh-my-pi)";
        homepage = "https://github.com/can1357/oh-my-pi";
        mainProgram = "omp";
        platforms = ["aarch64-darwin"];
      };
    };
in {
  # Exposed as a flake output so `nix-update --flake oh-my-pi` can find it.
  perSystem = {pkgs, ...}: {
    packages.oh-my-pi = mkOhMyPi pkgs;
  };

  flake.modules.homeManager.ohMyPi = {pkgs, ...}: {
    home.packages = [(mkOhMyPi pkgs)];
  };
}
