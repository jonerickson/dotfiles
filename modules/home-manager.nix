# Home Manager settings for nix-darwin. No users are declared here: the user config is
# applied separately via homeConfigurations in flake.nix.
{ config, ... }:

{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
  };
}
