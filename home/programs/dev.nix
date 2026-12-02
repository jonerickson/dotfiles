{
  config,
  pkgs,
  lib,
  ...
}:

let
  # google-cloud-sdk with extra components bundled in.
  gdk = pkgs.google-cloud-sdk.withExtraComponents (
    with pkgs.google-cloud-sdk.components;
    [
      cloud-sql-proxy
      gke-gcloud-auth-plugin
    ]
  );
in
{
  # Fail the build instead of silently installing an older Rust after a flake update.
  assertions = [
    {
      assertion = lib.versionAtLeast pkgs.rustc.version "1.99";
      message = "Rust must be at least 1.99 (nixpkgs has ${pkgs.rustc.version}); run `nix flake update`.";
    }
  ];

  # Only non-default settings; see POETRY_CONFIG_DIR below.
  xdg.configFile."pypoetry/config.toml".text = ''
    [virtualenvs]
    in-project = true
  '';

  home = {
    packages =
      with pkgs;
      [
        # Node
        bun

        # Ruby
        ruby_3_4
        cocoapods

        # Python
        poetry
        pyenv

        # Go
        go
        gopls

        # Rust
        rustc
        cargo
        rustfmt
        clippy
        rust-analyzer

        # Databases
        mysql84
        redis
        sqlite
        dbeaver-bin

        # Docker
        docker
        docker-compose

        # Kubernetes
        kubectl

        # Tools
        gnumake
        cmake
        pkg-config
        ripgrep
        fd
        fzf
        bat
        curl
        wget
        httpie
        mkcert
        ngrok
      ]
      ++ [
        gdk

        # System
        jq
        yq
        htop
        tree

        # Zip
        unzip
        p7zip

        # Additional Dev Tools
        pre-commit
        openssh
        rsync
        imagemagick
        ffmpeg

        # Browser Automation
        chromedriver

        # Text Editors
        nano
        vim
      ];

    sessionVariables = {
      POETRY_CACHE_DIR = "${config.home.homeDirectory}/.cache/poetry";
      # Without this, Poetry on macOS reads ~/Library/Application Support/pypoetry.
      POETRY_CONFIG_DIR = "${config.xdg.configHome}/pypoetry";
      PYENV_ROOT = "${config.home.homeDirectory}/.pyenv";
      GOPATH = "${config.home.homeDirectory}/go";
    };

    sessionPath = [
      # pyenv's Python ahead of Homebrew's python3 (an awscli dependency) in every shell,
      # including scripts and tools that never run .zshrc's `pyenv init`.
      "${config.home.homeDirectory}/.pyenv/shims"
      "/opt/homebrew/bin" # Home Manager's zsh doesn't run `brew shellenv`
      "${config.home.homeDirectory}/.local/bin" # Claude Code's native install
      "${config.home.homeDirectory}/.pyenv/bin"
      "${config.home.homeDirectory}/go/bin"
      "${config.home.homeDirectory}/.cargo/bin"
    ];

    # Generated dotfiles
    file = {
      ".pylintrc".text = ''
        [MASTER]
        load-plugins=pylint.extensions.docparams

        [MESSAGES CONTROL]
        disable=C0114,C0116,R0903,W0613

        [FORMAT]
        max-line-length=88
        good-names=i,j,k,ex,Run,_,id,pk

        [DESIGN]
        max-args=7
        max-attributes=12
        max-public-methods=25
      '';

      ".editorconfig".text = ''
        root = true

        [*]
        charset = utf-8
        end_of_line = lf
        insert_final_newline = true
        indent_style = space
        indent_size = 4
        trim_trailing_whitespace = true

        [*.{js,jsx,ts,tsx,json,css,scss,vue}]
        indent_size = 2

        [*.{yml,yaml}]
        indent_size = 2

        [*.md]
        trim_trailing_whitespace = false
      '';
    };
  };
}
