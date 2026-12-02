{pkgs, ...}: let
  version = "0.14.0";
  roamrun = pkgs.stdenvNoCC.mkDerivation {
    pname = "roamrun";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://github.com/mh-mobile/RoamRun/releases/download/v${version}/RoamRun-${version}.dmg";
      hash = "sha256-234BZqkMDHxnqr0fLaKeQduf/xKAoTDYOdKUVKObP3o=";
    };
    nativeBuildInputs = [pkgs._7zz];
    unpackPhase = ''
      7zz x -sns- -y "$src" RoamRun.app
    '';
    # Keep the upstream signature on the app and its CLI executable.
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications" "$out/bin"
      cp -R RoamRun.app "$out/Applications/"
      ln -s "$out/Applications/RoamRun.app/Contents/MacOS/RoamRun" "$out/bin/roamrun"
      runHook postInstall
    '';
  };
in {home.packages = [roamrun];}
