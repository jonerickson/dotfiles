# Dotfiles

Declarative macOS setup built on a Nix flake. It has two parts, applied separately:

- **Home Manager** (`home/`): user packages, shell, Git, SSH, dotfiles, and global npm/pip/Composer packages and Claude Code plugins.
- **nix-darwin** (`modules/darwin/`): macOS defaults, the application firewall, and Homebrew (taps, formulae, GUI apps).

Agents working in this repo should read [`CLAUDE.md`](CLAUDE.md).

## Daily use

Edit the relevant file (see [Where things go](#where-things-go)), then apply the part you changed:

```bash
# Home Manager (anything under home/)
nix run .#homeConfigurations.jonerickson.activationPackage

# nix-darwin (anything under modules/darwin/)
nix build .#darwinConfigurations.jonerickson.system
sudo ./result/sw/bin/darwin-rebuild activate
```

New files must be `git add`ed before applying — flakes ignore untracked files. They don't need to be committed.

Other commands:

```bash
nix flake check            # quick evaluation check
nixfmt <file>.nix          # format
nix flake update           # update all inputs (see Homebrew → Updating before doing this)
```

## Where things go

| Add or change…                        | File                            | Apply  |
|---------------------------------------|---------------------------------|--------|
| CLI tool or language from nixpkgs     | `home/programs/dev.nix`         | home   |
| PHP / global Composer package         | `home/programs/composer.nix`    | home   |
| Global npm package                    | `home/programs/npm.nix`         | home   |
| Global pip package                    | `home/programs/python.nix`      | home   |
| Claude Code plugin or marketplace     | `home/programs/claude.nix`      | home   |
| Shell aliases and init                | `home/programs/zsh.nix`         | home   |
| Git, `gh`, global gitignore           | `home/programs/git.nix`         | home   |
| SSH hosts                             | `home/programs/ssh.nix`         | home   |
| GUI app, Homebrew formula, or tap     | `modules/darwin/homebrew.nix`   | darwin |
| macOS defaults                        | `modules/darwin/system.nix`     | darwin |
| Firewall                              | `modules/darwin/networking.nix` | darwin |

Two different removal behaviors to know about:

- **npm, pip, and Claude plugins are add-only.** They're installed by scripts that run on each home apply. Removing an entry doesn't uninstall it — do that by hand (e.g. `npm uninstall -g <pkg>`). Composer is the exception: its script runs `composer global update`, which removes unlisted packages and upgrades the rest. None of these scripts stop the apply on failure, so check the output.
- **Homebrew removes anything not declared.** `cleanup = "zap"` uninstalls any formula or cask missing from `homebrew.nix`, including ones you installed by hand, and every darwin apply upgrades all Homebrew packages.

## Fresh Mac setup

1. **Install Xcode Command Line Tools** (provides `git`):
   ```bash
   xcode-select --install
   ```

2. **Install Nix** with the Determinate installer (flakes are enabled by default; nix-darwin is configured to leave the Nix daemon to Determinate):
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
   ```
   Open a new terminal afterwards.

3. **Clone and apply both parts:**
   ```bash
   git clone https://github.com/jonerickson/dotfiles.git ~/Code/dotfiles
   cd ~/Code/dotfiles
   nix run .#homeConfigurations.jonerickson.activationPackage
   nix build .#darwinConfigurations.jonerickson.system
   sudo ./result/sw/bin/darwin-rebuild activate
   ```

4. **Install the tools Nix doesn't manage.** The activation scripts skip silently until these exist:
   - **nvm** in `~/.config/nvm`, then `nvm install <version>` and `nvm alias default <full version>` (e.g. `24.22.1`, not `24`).
   - **A pyenv Python:** `pyenv install 3.12 && pyenv global 3.12`.
   - **Claude Code** via its native installer (expects `~/.local/bin/claude`).
   - **Laravel Herd** (PHP for local sites).
   - **Laravel CLI:** `curl -fsSL https://laravel.com/install.sh | sh`. Ignore its "Permission denied" on `.zshrc`; `zsh.nix` already puts `~/.laravel/bin` on PATH, ahead of Herd's `laravel`.
   - **SSH keys** `~/.ssh/id_rsa` and `~/.ssh/id_leasecake`, used by the `gh-personal` and `gh-leasecake` hosts in `ssh.nix`.

5. **Apply Home Manager again** to install the npm, pip, and Claude Code packages.

## Repository layout

```
flake.nix                  inputs and the two outputs
flake.lock                 pinned versions of every input (including Homebrew itself)
home/default.nix           Home Manager entry point; imports home/programs/*
home/programs/             one module per area (claude, composer, dev, git, npm, python, ssh, zsh)
home/dotfiles/herd.zsh     Herd's shell setup, linked to ~/.herd and sourced by zsh
home/secrets.yaml          sops-encrypted secrets (optional)
modules/darwin/            system.nix, homebrew.nix, networking.nix
modules/home-manager.nix   Home Manager options for nix-darwin (does not apply the home config)
```

## Secrets (optional)

Secrets use [sops-nix](https://github.com/Mic92/sops-nix) with an age key. It's enabled only when `home/secrets.yaml` exists, and **no secrets are currently declared**, so you can skip this until you need one.

1. **Get an age key** at `~/.config/sops/age/keys.txt` — copy it from your old machine, or create one:
   ```bash
   mkdir -p ~/.config/sops/age && age-keygen -o ~/.config/sops/age/keys.txt
   ```
2. **Create the local sops config** (it's gitignored) and put your public key (`age-keygen -y ~/.config/sops/age/keys.txt`) in it:
   ```bash
   cp .sops.yaml.example .sops.yaml
   ```
3. **Edit secrets** — this decrypts, opens your editor, and re-encrypts on save:
   ```bash
   sops home/secrets.yaml
   ```
4. **Declare each secret** under `sops.secrets` in `home/default.nix` so Home Manager makes it available, then apply.

Only ever commit the encrypted `home/secrets.yaml`.

## Homebrew

Homebrew itself is installed by [nix-homebrew](https://github.com/zhaofengli/nix-homebrew) (`modules/darwin/system.nix`). The package list is in `modules/darwin/homebrew.nix`.

### Updating

The `brew` program is pinned by `flake.lock`, but taps update themselves on every darwin apply. When a tap starts using a newer formula feature than the pinned `brew` supports, activation fails with something like:

```
Error: shivammathur/php/php: undefined method 'compatibility_version'
```

The fix is to update the flake so `brew` moves forward — not to pin the tap, which auto-update would undo. Always update everything together:

```bash
nix flake update                                   # no arguments
nix build .#darwinConfigurations.jonerickson.system # safe; changes nothing
sudo ./result/sw/bin/darwin-rebuild activate        # only once the build succeeds
```

`nixpkgs`, `darwin`, and `nix-homebrew` must move together. Updating one alone fails with errors like `attribute 'ruby_4_0' missing` or `nixos-render-docs: --toc-depth has been removed`. If an update goes wrong, `git checkout flake.lock` reverts it.

### Tap trust

Homebrew refuses to load formulae from non-official taps until they're trusted, and activation fails outright:

```
Error: Refusing to load formula pomerium/tap/pomerium-cli from untrusted tap pomerium/tap.
```

`homebrew.nix` writes the trust list before each activation from `trustedTaps`. When adding a tap, add it to **both** `trustedTaps` and `taps`. `shivammathur/php` is trusted even though it's not listed in `taps`, because the PHP extension formulae depend on it.

The script writes the trust file to four locations because activation runs `brew` as root via `sudo` without `XDG_CONFIG_HOME`, so it doesn't read the same file your terminal does. That also means **`brew` working in your terminal doesn't prove activation will work**. To see what brew actually reads, run `brew trust --json=v1`.

### PHP extensions and Herd

`grpc@8.5`, `protobuf@8.5`, and `pcov@8.5` are Homebrew formulae used by Laravel Herd, not by the Nix PHP. Herd loads them through `~/Library/Application Support/Herd/config/php/85/zz-cake.ini`, which is generated by Leasecake's `cake onboard` — don't edit it.

If PHP warns `Unable to load dynamic library '/opt/homebrew/opt/pcov@8.5/pcov.so'`, the ini is fine and the extension just isn't installed. Check with `ls /opt/homebrew/opt/pcov@8.5`, then run a darwin apply to install it.
