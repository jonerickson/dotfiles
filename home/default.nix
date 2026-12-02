{
  config,
  pkgs,
  lib,
  username,
  ...
}:

{
  imports = [
    ./programs/claude.nix
    ./programs/composer.nix
    ./programs/dev.nix
    ./programs/git.nix
    ./programs/npm.nix
    ./programs/python.nix
    ./programs/ssh.nix
    ./programs/zsh.nix
  ];

  programs.home-manager.enable = true;

  # Enabled only when secrets.yaml exists (and is git-tracked). No secrets are declared yet;
  # add entries to `secrets` to expose values from secrets.yaml.
  sops = lib.mkIf (builtins.pathExists ./secrets.yaml) {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    secrets = { };
  };

  home = {
    username = username;
    homeDirectory = "/Users/${username}";
    stateVersion = "25.05"; # Not a package version; don't bump without reading the HM release notes.

    packages = with pkgs; [
      # Nix
      nixfmt

      # Secrets management
      sops
      age
    ];

    sessionVariables = {
      EDITOR = "nano";
      BROWSER = "open";
    };
  };

  # Exports XDG_CONFIG_HOME, which the nvm paths in npm.nix and zsh.nix rely on.
  xdg = {
    enable = true;
  };
}
