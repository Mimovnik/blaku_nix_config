{
  flake.modules.homeManager.neovim = {
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      withRuby = false;
      withPython3 = false;
      viAlias = true;
      vimAlias = true;
      extraConfig = ''
        " Exit insert mode with jk
        inoremap jk <Esc>

        " Use system clipboard
        set clipboard=unnamedplus
      '';
    };
  };
}
