{ config, pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory; # Keep .zshrc in $HOME
    enableCompletion = true;
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;

    shellAliases = {
      ll = "ls -lah";
      la = "ls -la";
      l = "ls -l";
      grep = "grep --color=auto";
      ".." = "cd ..";
      "..." = "cd ../..";
      art = "php artisan $@";
      code = "cd ~/Code";
      k = "kubectl";
    };

    initContent = ''
      # Load Nix daemon environment (multi-user installation)
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      fi

      # Herd's PATH and ini settings (Herd can't edit the read-only, HM-managed .zshrc)
      if [[ -f "$HOME/.herd" ]]; then
        source "$HOME/.herd"
      fi

      # Laravel CLI (https://laravel.com/install.sh, not managed by Nix). Its installer can't
      # edit the read-only .zshrc, so add it here, after Herd, so its `laravel` wins over
      # the one Herd ships.
      export PATH="$HOME/.laravel/bin:$PATH"

      # Initialize pyenv
      if command -v pyenv >/dev/null 2>&1; then
        eval "$(pyenv init --path)"
        eval "$(pyenv init -)"
      fi

      # Load nvm
      export NVM_DIR="''${XDG_CONFIG_HOME:-$HOME/.nvm}/nvm"
      [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

      # Custom functions
      mkcd() {
        mkdir -p "$1" && cd "$1"
      }

      # History configuration (enhanced)
      export HISTSIZE=10000
      export SAVEHIST=10000
      export HISTFILE="$HOME/.zsh_history"

      # Zsh options for better history
      setopt HIST_IGNORE_DUPS
      setopt HIST_IGNORE_ALL_DUPS
      setopt HIST_FIND_NO_DUPS
      setopt HIST_SAVE_NO_DUPS
      setopt SHARE_HISTORY
      setopt APPEND_HISTORY
      setopt INC_APPEND_HISTORY
      setopt HIST_REDUCE_BLANKS
      setopt HIST_VERIFY
    '';

    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [
        "poetry"
        "git"
        "brew"
        "macos"
        "docker"
        "docker-compose"
        "npm"
        "yarn"
        "composer"
        "laravel"
        "symfony"
      ];
    };
  };

  # Write custom zsh files
  home.file.".herd".source = ../dotfiles/herd.zsh;
}
