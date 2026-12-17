{
  lib,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  aria2,
  coreutils,
  curl,
  gh,
  gnutar,
  gzip,
  jq,
  steam,
  util-linux,
}: let
  version = "5.9.0";
  # Unreal's MainFrame module loads the embedded Chromium browser.
  runtime =
    (steam.override {
      extraPkgs = pkgs: with pkgs; [at-spi2-core libxcomposite nspr nss];
    }).run;
  # Epic's Installed Build writes to its own directory. Keep it user-owned.
  root = "\${XDG_DATA_HOME:-$HOME/.local/share}/UnrealEngine/${version}";
  installer = writeShellApplication {
    name = "unreal-install";
    runtimeInputs = [aria2 coreutils curl gh gnutar gzip jq util-linux];
    text = ''
      root="${root}"
      layers=${./unreal-layers.sha256}
      ${builtins.readFile ./unreal-install.sh}
    '';
  };
  editor = writeShellApplication {
    name = "UnrealEditor";
    text = ''
      export UNREAL_ENGINE_ROOT="${root}"
      if [[ ! -x "$UNREAL_ENGINE_ROOT/Engine/Binaries/Linux/UnrealEditor" ]]; then
        ${lib.getExe installer}
      fi
      exec ${lib.getExe runtime} "$UNREAL_ENGINE_ROOT/Engine/Binaries/Linux/UnrealEditor" "$@"
    '';
  };
  desktop = makeDesktopItem {
    name = "unreal-editor";
    desktopName = "Unreal Engine ${version}";
    exec = "${lib.getExe editor} %f";
    categories = ["Development" "Graphics"];
  };
in
  symlinkJoin {
    name = "unreal-engine-${version}";
    paths = [installer editor desktop];
    meta.mainProgram = "UnrealEditor";
  }
