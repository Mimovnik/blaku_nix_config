{
  flake.modules.darwin.base =
    { pkgs, inputs, ... }:
    let
      pkgsUnstable = import inputs.nixpkgs-unstable { inherit (pkgs) system; };
    in
    {
      environment.systemPackages = with pkgs; [
        curl
        wget
        nixfmt
        nixd
        nh
        fastfetch
        awscli2
        just-lsp
        pkgsUnstable.gemini-cli
      ];

      nix.package = pkgs.lixPackageSets.stable.lix;
    };
}
