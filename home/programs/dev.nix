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
  home = {
    packages =
      with pkgs;
      [
        # IDE
        jetbrains.phpstorm

        # Node
        bun

        # Ruby
        ruby_3_3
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
        postman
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
      POETRY_HOME = "${config.home.homeDirectory}/.poetry";
      POETRY_CACHE_DIR = "${config.home.homeDirectory}/.cache/poetry";
      PYENV_ROOT = "${config.home.homeDirectory}/.pyenv";
      GOPATH = "${config.home.homeDirectory}/go";
    };

    sessionPath = [
      "/opt/homebrew/bin" # Home Manager's zsh doesn't run `brew shellenv`
      "${config.home.homeDirectory}/.local/bin" # Claude Code's native install
      "${config.home.homeDirectory}/.poetry/bin"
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

      ".poetry/config.toml".text = ''
        [virtualenvs]
        create = true
        in-project = true
        path = "{cache-dir}/virtualenvs"

        [repositories]

        [installer]
        parallel = true

        [cache]
        dir = "${config.home.homeDirectory}/.cache/poetry"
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
