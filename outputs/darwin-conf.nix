{inputs}: {
  mini = inputs.nix-darwin.lib.darwinSystem {
    system = "aarch64-darwin";

    modules = [
      ../system/modules/darwin/tailscale-exit-routes.nix
      ({
        lib,
        pkgs,
        ...
      }: {
        system = {
          primaryUser = "kosumi";
          stateVersion = 4;
          # nix-darwin leaves existing unmanaged accounts' login shells untouched.
          activationScripts.postActivation.text = ''
            /usr/bin/dscl . -create /Users/kosumi UserShell /run/current-system/sw/bin/fish
          '';
        };
        launchd.daemons.nix-darwin-auto-upgrade = let
          flake = "github:KaminariOS/nix-flake-config/dev#mini";
          logFile = "/var/log/nix-darwin-auto-upgrade.log";
        in {
          serviceConfig = {
            # Stable paths keep system switches from unloading their own updater.
            ProgramArguments = [
              "/bin/sh"
              "-c"
              ("/bin/wait4path /nix/store && exec "
                + lib.escapeShellArgs [
                  "/run/current-system/sw/bin/darwin-rebuild"
                  "switch"
                  "--flake"
                  flake
                  "--refresh"
                ])
            ];
            EnvironmentVariables = {
              HOME = "/var/root";
              PATH = "/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin";
            };
            ProcessType = "Background";
            StartCalendarInterval = [
              {
                Hour = 0;
                Minute = 30;
              }
            ];
            StandardOutPath = logFile;
            StandardErrorPath = logFile;
          };
        };

        ids.gids.nixbld = 350;
        programs.fish.enable = true;
        users.users.kosumi = {
          home = "/Users/kosumi";
          shell = pkgs.fish;
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJrWwGk9L6aGeJUflLOY25e7Aaa/AfDU51irnmchw1Zw thinker@example.com"
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFLoU1JxHTj1lKrLlR0bxDpO8IOm82yPL0ws+CGOwpxr herdr"
          ];
        };

        nix.settings = {
          experimental-features = ["nix-command" "flakes"];
          trusted-users = ["root" "kosumi"];
          require-sigs = false;
          sandbox = false;
        };

        services.tailscale.enable = true;
        environment.systemPackages = [pkgs.tailscale];
      })
    ];
  };
}
