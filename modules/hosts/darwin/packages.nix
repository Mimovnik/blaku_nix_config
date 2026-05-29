{
  flake.modules.darwin.base = {
    pkgs,
    inputs,
    ...
  }: let
    pkgsUnstable = import inputs.nixpkgs-unstable {
      system = pkgs.stdenv.hostPlatform.system;
    };
  in {
    environment.systemPackages = with pkgs; [
      curl
      wget
      gh
      alejandra
      nixd
      nh
      nix-update
      fastfetch
      awscli2
      just-lsp
      pkgsUnstable.gemini-cli
      docling
    ];

    nix.package = pkgs.lixPackageSets.stable.lix;
  };
}
