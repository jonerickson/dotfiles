{ username, ... }:

let
  # Every tap is both tapped and trusted. shivammathur/php is a dependency of the
  # shivammathur/extensions formulae, so it must be listed too.
  trustedTaps = [
    "aws/tap"
    "hashicorp/tap"
    "heroku/brew"
    "minio/stable"
    "pomerium/tap"
    "shivammathur/extensions"
    "shivammathur/php"
  ];
in
{
  # Non-official taps must be trusted before Homebrew loads their formulae;
  # the check is on by default and raises rather than prompts. Activation runs
  # brew under `sudo --user`, which leaves SUDO_USER=root and drops
  # XDG_CONFIG_HOME, so brew resolves its trust store against root's home and
  # the `~/.homebrew` fallback. Seed every candidate path.
  system.activationScripts.preActivation.text = ''
        for configHome in \
          /var/root/.homebrew \
          /var/root/.config/homebrew \
          /Users/${username}/.homebrew \
          /Users/${username}/.config/homebrew
        do
          mkdir -p "$configHome"
          cat > "$configHome/trust.json" <<'TRUSTJSON'
    ${builtins.toJSON { trustedtaps = trustedTaps; }}
    TRUSTJSON
          chmod 600 "$configHome/trust.json"
        done
        chown -R ${username} /Users/${username}/.homebrew /Users/${username}/.config/homebrew
  '';

  homebrew = {
    enable = true;
    # Every darwin apply updates taps and upgrades all packages. "zap" uninstalls any
    # formula or cask not declared below (including hand-installed ones) with its data.
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "zap";
    };
    taps = trustedTaps;
    brews = [
      # Libraries pyenv-built Pythons link against. Declared so "zap" doesn't remove them
      # when nothing else depends on them (that broke `import ssl` once).
      "gettext"
      "ncurses"
      "openssl@3"
      "readline"
      "sqlite"
      "tcl-tk"
      "xz"
      "zlib"

      "aws-iam-authenticator"
      "awscli"
      "doctl"
      "eksctl"
      "helm"
      "heroku/brew/heroku"
      "minio/stable/mc"
      "opentofu"
      "pomerium-cli"
      "shivammathur/extensions/grpc@8.5"
      "shivammathur/extensions/protobuf@8.5"
      "shivammathur/extensions/pcov@8.5"
      "postgresql@18"
      "qpdf"
      "stripe-cli"
      # Homebrew core dropped Terraform after its license change; HashiCorp publishes it here.
      "hashicorp/tap/terraform"
    ];
    casks = [
      "1password"
      "1password-cli"
      "discord"
      "docker-desktop"
      "ghostty"
      "headlamp"
      "google-chrome"
      "phpstorm"
      "postman"
      "pycharm"
      "raycast"
      "slack"
      "spotify"
      "sublime-text"
      "tableplus"
    ];
  };
}
