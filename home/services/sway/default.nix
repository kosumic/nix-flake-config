{
  config,
  lib,
  pkgs,
  ...
}: let
  memoryCheck = pkgs.writeShellApplication {
    name = "sway-memory-check";
    runtimeInputs = [pkgs.procps pkgs.gawk pkgs.libnotify];
    text = ''
      for pid in $(pgrep -u "$UID" -x sway || true); do
        # Include swapped pages: the previous leak was mostly swapped out.
        if ! memory_kib=$(awk '/^(VmRSS|VmSwap):/ { total += $2 } END { print total + 0 }' "/proc/$pid/status"); then
          continue
        fi
        echo "Sway PID $pid: $((memory_kib / 1024)) MiB RAM + swap"
        if (( memory_kib >= 2 * 1024 * 1024 )); then
          notify-send --urgency=critical --app-name="Sway memory monitor" \
            "Sway is using unusually high memory" \
            "RAM + swap: $((memory_kib / 1024)) MiB. Save your work, then log out and back in to release it."
        fi
      done
    '';
  };
in {
  config = lib.mkIf config.ar.home.desktop.sway.enable {
    wayland.windowManager.sway = import ./settings.nix {inherit config lib pkgs;};
    ar.home.services.randomWallpaper.enable = true;

    systemd.user.services.sway-memory-check = {
      Unit = {
        Description = "Check Sway for excessive RAM and swap usage";
        After = ["sway-session.target"];
        PartOf = ["sway-session.target"];
      };
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe memoryCheck;
      };
    };
    systemd.user.timers.sway-memory-check = {
      Unit = {
        Description = "Monitor Sway memory every five minutes";
        PartOf = ["sway-session.target"];
      };
      Timer = {
        OnActiveSec = "1min";
        OnUnitActiveSec = "5min";
      };
      Install.WantedBy = ["sway-session.target"];
    };

    xdg.portal = {
      enable = true;
      configPackages = [pkgs.xdg-desktop-portal-wlr];
      extraPortals = [pkgs.xdg-desktop-portal-wlr];
    };
  };
}
