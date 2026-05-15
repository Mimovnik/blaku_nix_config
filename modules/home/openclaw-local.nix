{inputs, ...}: {
  flake.modules.homeManager.openclawLocal = import "${inputs.personal-agent}/nix/openclaw-local.nix";
}
