# CLAUDE.md

Guidance for AI agents working in this repo. For human setup and background, see `README.md`.

## What this is

Nix flake for one macOS machine (`aarch64-darwin`, user `jonerickson`) with two independent outputs, applied separately:

- `homeConfigurations.jonerickson` — standalone Home Manager: user packages, dotfiles, shell, and activation scripts. Entry: `home/default.nix`.
- `darwinConfigurations.jonerickson` — nix-darwin: macOS defaults, firewall, Homebrew. Entry: the modules listed in `flake.nix`.

The darwin config does **not** apply the Home Manager config (`modules/home-manager.nix` sets options only; no `home-manager.users`).

## Rules

- Edit and validate only. **Never** run the apply commands, `darwin-rebuild`, or `sudo`, and don't commit or push unless asked. The user applies and commits.
- Never decrypt or print secrets (`sops -d`, `cat` of decrypted output). Never commit `.sops.yaml` (gitignored) or a plaintext `home/secrets.yaml`.
- Flakes only see git-tracked files. After creating a new file, `git add` it (staging is enough) or evaluation fails with "path does not exist".
- Use the `username` module argument instead of hardcoding `jonerickson`.

## Validate a change

```bash
nixfmt <changed .nix files>     # `nix fmt` is not configured
nix flake check                 # fast, but shallow
nix build --dry-run .#homeConfigurations.jonerickson.activationPackage   # full eval, home
nix build --dry-run .#darwinConfigurations.jonerickson.system            # full eval, darwin
```

Run the dry-run for whichever layer you touched. "Git tree is dirty" warnings are expected.

## Apply (reference only — the user runs these)

```bash
nix run .#homeConfigurations.jonerickson.activationPackage                     # home
nix build .#darwinConfigurations.jonerickson.system && sudo ./result/sw/bin/darwin-rebuild activate   # darwin
```

## Where things go

| To change…                          | Edit                                                    | Layer  |
|-------------------------------------|---------------------------------------------------------|--------|
| CLI tool / language from nixpkgs    | `home/programs/dev.nix` (`home.packages`, grouped by `# Category`) | home   |
| PHP, Composer, global Composer pkgs | `home/programs/composer.nix` (`.composer/composer.json`) | home   |
| Global npm packages                 | `home/programs/npm.nix` (`npmGlobalPackages`; add to `allow-scripts` if it needs install scripts) | home   |
| Global pip packages                 | `home/programs/python.nix` (`pythonGlobalPackages`)      | home   |
| Claude Code plugins / marketplaces  | `home/programs/claude.nix`                              | home   |
| Shell aliases, init, Oh My Zsh      | `home/programs/zsh.nix`                                 | home   |
| Git config, global ignores, `gh`    | `home/programs/git.nix`                                 | home   |
| SSH hosts                           | `home/programs/ssh.nix`                                 | home   |
| Env vars / PATH                     | `home.sessionVariables` / `home.sessionPath` in the owning module | home   |
| Generated dotfile                   | `home.file."<path>".text` in the owning module           | home   |
| Verbatim file to source             | `home/dotfiles/` + `home.file."<path>".source`          | home   |
| GUI app (cask), brew formula, tap   | `modules/darwin/homebrew.nix` — taps go in `trustedTaps` | darwin |
| macOS defaults, nix-homebrew        | `modules/darwin/system.nix`                             | darwin |
| Firewall                            | `modules/darwin/networking.nix`                         | darwin |
| Secrets                             | `home/default.nix` (`sops.secrets`) + `home/secrets.yaml` (user edits via `sops`) | home   |

Install each tool once: GUI apps as Homebrew casks, CLI tools from nixpkgs unless only Homebrew has them. Check both `dev.nix` and `homebrew.nix` before adding.

## Activation scripts (home layer)

These run on every home apply, outside Nix's guarantees:

| Script                  | File          | Behavior |
|-------------------------|---------------|----------|
| `composerGlobalInstall` | `composer.nix` | `composer global update` — upgrades everything (`*` constraints) and removes packages no longer listed |
| `npmGlobalInstall`      | `npm.nix`      | `npm i -g` into nvm's default Node |
| `pythonGlobalInstall`   | `python.nix`   | `pip install --upgrade` into the pyenv global version only |
| `claudePlugins`         | `claude.nix`   | `claude plugin marketplace add` / `plugin install` |

npm, pip, and Claude plugins are **add-only** (removing an entry does not uninstall it); Composer is not. All four **fail soft** (`|| true` or a warning), so read the apply output for errors. Each silently skips if its tool is missing (nvm, pyenv Python, `~/.local/bin/claude`).

## Footguns

- **Homebrew `cleanup = "zap"`**: on darwin apply, any brew/cask not listed in `homebrew.nix` is uninstalled with its data — unlike the add-only scripts above. `autoUpdate`/`upgrade` also upgrade everything on each apply. Libraries that non-Homebrew software links against (e.g. pyenv Pythons → `openssl@3`) must be declared, or zap removes them once no formula depends on them.
- **Flake updates**: run `nix flake update` with no arguments; `nixpkgs`, `darwin`, and `nix-homebrew` must move together (see README → Homebrew).
- **One nixpkgs channel**: `nixpkgs` tracks `nixpkgs-unstable`; there is no stable channel.
- **nvm version lookup**: `npm.nix` globs `v<alias/default>*` and takes the first match, so a partial alias like `24` can pick an older patch. Keep `~/.config/nvm/alias/default` a full version (e.g. `24.22.1`).
- **Secrets**: sops is enabled only if `home/secrets.yaml` exists; no secrets are currently declared. `.sops.yaml` is local-only (copy from `.sops.yaml.example`).
- **Homebrew tap trust**: an untrusted tap fails darwin activation; see the comment in `homebrew.nix` and README → Homebrew.

## Conventions

- Format with `nixfmt`. Module header: `{ config, pkgs, lib, ... }:` with only the arguments used.
- Keep package lists grouped under `# Category` comments; keep the npm and pip lists alphabetical.
- Small generated configs go inline as `.text` or `builtins.toJSON`; files that are sourced verbatim go in `home/dotfiles/`.
- Comments explain *why* (non-obvious behavior, ordering, workarounds), not what the code says.
