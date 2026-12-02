{ config, lib, ... }:

let
  npmGlobalPackages = [
    "@expo/ngrok"
    "@laravel/cloud-cli"
    "@mermaid-js/mermaid-cli"
    "@railway/cli"
    "eas-cli"
    "expo"
    "happy"
    "marked"
    "mint"
    "opencode-ai"
    "puppeteer"
    "vercel"
    "workos"
    "zapier-platform-cli"
  ];
in
{
  home = {
    file.".npmrc".text = ''
      cache=${config.home.homeDirectory}/.npm-cache
      init-author-name=Jon Erickson
      init-author-email=jon@deschutesdesigngroup.com
      init-license=MIT
      save-exact=true
      allow-scripts=@parcel/watcher,@railway/cli,esbuild,happy,keytar,opencode-ai,protobufjs,puppeteer,sharp
    '';

    # Installs into nvm's default Node; skipped if nvm or that version is missing. Add-only:
    # removing an entry does not uninstall it. The version dir is found by globbing
    # v<alias/default>* and taking the first match, so keep the alias a full version
    # (e.g. 24.22.1); a partial one like "24" can match an older patch.
    activation.npmGlobalInstall = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      NVM_DIR="''${XDG_CONFIG_HOME:-$HOME/.config}/nvm"
      NVM_DEFAULT=$(cat "$NVM_DIR/alias/default" 2>/dev/null)
      NODE_DIR=$(ls -d "$NVM_DIR/versions/node/v$NVM_DEFAULT"* 2>/dev/null | head -1)
      NPM_BIN="$NODE_DIR/bin/npm"

      export PATH="$NODE_DIR/bin:$PATH"
      if [ -x "$NPM_BIN" ] && [ ${builtins.toString (builtins.length npmGlobalPackages)} -gt 0 ]; then
        echo "Running npm global install..."
        $DRY_RUN_CMD "$NPM_BIN" i -g ${lib.concatStringsSep " " npmGlobalPackages} || true
      fi
    '';
  };
}
