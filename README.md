# nix_config

## Linux-builder

Domyślnie linux-builder (do budowania paczek linuxowych na macu) zajmuje zasoby nawet, gdy nic nie jest budowane.

`lbctl` (linux-builder control) to wrapper na `launchctl` do zarządzania linux-builderem.

Dostępne komendy:

- `lbctl start`
- `lbctl stop`
- `lbctl restart`
- `lbctl status`

## Bootstrap nowej maszyny

1. **SSH key** — wgraj `~/.ssh/id_ed25519` (z 1Password / starego maca), `chmod 600`.
   To jedyny prawdziwy sekret — z niego wyprowadza się wszystko inne.

2. **Nazwa hosta** (np. `airM4`):
   ```sh
   sudo scutil --set HostName airM4
   sudo scutil --set ComputerName airM4
   sudo scutil --set LocalHostName airM4
   ```

3. **Xcode tools**:
   ```sh
   xcode-select --install
   ```

4. **Lix** (alternatywna implementacja Nixa):
   ```sh
   curl -sSf -L https://install.lix.systems/lix | sh -s -- install
   ```

5. **Klonowanie repo**:
   ```sh
   git clone <to-repo> ~/.config/nix
   git clone git@github.com:Blaku03/personal-agent.git ~/code/personal-agent
   ```
   (Prywatne `personal-agent` jest wymagane — z niego idą identity docs OpenClawa
   i moduł z `auth.profiles`. Fetch po SSH używa tego samego klucza.)

6. **Pierwszy build**:
   ```sh
   nix run nix-darwin --extra-experimental-features "nix-command flakes" -- \
     switch --flake ~/.config/nix#airM4
   ```

   Activation wykona automatycznie:
   - Wygeneruje `~/.config/sops/age/keys.txt` z SSH key (dla `sops` CLI)
   - sops-nix odszyfruje sekrety i poda je aplikacjom jako pliki w `$XDG_RUNTIME_DIR/secrets`
   - Zlinkuje dokumenty z `~/code/personal-agent/documents/` do `~/.openclaw/workspace/`

Po tym wszystko działa.

## Prywatna konfiguracja (personal-agent)

Niektóre dane (email w `auth.profiles` openclaw, identity docs agenta)
trzymamy poza tym publicznym repo. Są w prywatnym `personal-agent`, podpiętym
jako flake input po SSH:

```nix
personal-agent = {
  url = "git+ssh://git@github.com/Blaku03/personal-agent.git";
  flake = false;
};
```

Wzorzec: w `modules/home/<name>.nix` w tym repo trzymamy tylko **wiring**
(`import "${inputs.personal-agent}/nix/<name>.nix"`), a rzeczywiste dane
żyją w prywatnym repo. Commit jest pinowany przez `flake.lock`. Bump:
`nix flake update personal-agent`.

Dokumenty (`AGENTS.md`, `SOUL.md`, etc.) linkujemy z lokalnego working copy
(`~/code/personal-agent/documents/`), nie z flake inputu — żeby edycje były
od razu widoczne bez `flake update` cyklu.

## Sekrety (sops-nix)

Łańcuch zaufania:

```
~/.ssh/id_ed25519
       │
       ├──→ activation generuje ~/.config/sops/age/keys.txt → sops CLI (sops edit)
       │
       └──→ sops-nix konwertuje w locie → deszyfracja przy darwin-rebuild
```

Klucz age (publiczny i prywatny) jest **deterministycznie wyprowadzany** z SSH key —
nie ma osobnego sekretu do pilnowania.

### Dodawanie nowego sekretu

```sh
sops edit secrets/secrets.yaml
```

Wpisz parę `klucz: wartość`, zapisz — sops zaszyfruje automatycznie.
Potem w module home-manager dodaj:

```nix
sops.secrets.my_secret = {};   # sopsFile bierze z defaultSopsFile w modules/home/sops.nix
```

W runtime sekret jest pod `config.sops.secrets.my_secret.path` (ścieżka do
odszyfrowanego pliku). Przykład: token openclaw w `modules/home/openclaw.nix`.

### Rotacja klucza

Jeśli kiedyś zmienisz SSH key, wyciągnij nowy age public:
```sh
ssh-to-age < ~/.ssh/id_ed25519.pub
```
Podmień w `.sops.yaml`, potem `sops updatekeys secrets/*.yaml`.
