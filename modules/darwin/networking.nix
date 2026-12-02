{ ... }:

let
in
{
  networking.applicationFirewall.enable = true;
  networking.applicationFirewall.enableStealthMode = true;
  networking.applicationFirewall.allowSigned = true;
  networking.applicationFirewall.allowSignedApp = true;
  # Takes precedence over the allowSigned* settings above.
  networking.applicationFirewall.blockAllIncoming = true;
}
