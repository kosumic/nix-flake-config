let
  scripts = {
    homeProfile,
    lib,
    pkgs,
    ...
  }: let
    gen-ssh-key = pkgs.callPackage ./gen-ssh-key.nix {inherit pkgs;};
    kls = pkgs.callPackage ./keyboard-layout-switch.nix {inherit pkgs;};
    szp = pkgs.callPackage ./show-zombie-parents.nix {inherit pkgs;};
  in {
    home.packages =
      [
        gen-ssh-key # generate ssh key and add it to the system
        kls # switch keyboard layout
        szp # show zombie parents
        # hms       # custom home-manager switcher that considers the current DISPLAY
      ]
      ++ lib.optionals (builtins.elem homeProfile ["kosumi@thinker" "kosumi@savior"]) [
        (pkgs.callPackage ./unreal-engine.nix {})
      ]
      ++ lib.optionals (homeProfile == "kosumi@thinker") [
        pkgs.moonlight-qt
        (pkgs.writeShellApplication {
          name = "play-savior";
          runtimeInputs = [pkgs.openssh pkgs.moonlight-qt pkgs.sway pkgs.jq];
          text = builtins.readFile ./play-savior.sh;
        })
      ];
  };
in [scripts]
