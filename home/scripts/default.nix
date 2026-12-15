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
      ++ lib.optionals (homeProfile == "kosumi@thinker") [
        pkgs.moonlight-qt
        (pkgs.writeShellApplication {
          name = "play-savior";
          runtimeInputs = [pkgs.openssh pkgs.moonlight-qt];
          text = ''
            # Sway powers down the laptop panel when idle, which stops screen capture.
            ssh savior 'swaymsg -s "$XDG_RUNTIME_DIR"/sway-ipc.*.sock output eDP-1 power on'
            # Leave room for protocol headers within Tailscale's 1280-byte MTU.
            exec moonlight stream savior Desktop --resolution 1920x1200 --fps 60 \
              --bitrate 20000 --packet-size 1200 --video-codec HEVC --video-decoder hardware "$@"
          '';
        })
      ];
  };
in [scripts]
