{
  lib,
  pkgs,
  ...
}: {
  services = {
    acpid.enable = true;
    fwupd.enable = true;
    upower.enable = true;
    logind.settings.Login.HandleLidSwitch = "ignore";
    gvfs.enable = true;
    tailscale = {
      enable = true;
      openFirewall = true;
      extraSetFlags = [
        "--accept-dns=true"
        "--exit-node-allow-lan-access=true"
      ];
    };
    v2raya = {
      enable = true;
      package = pkgs.callPackage ../packages/v2raya.nix {};
    };

    resolved = {
      enable = true;
      settings.Resolve = {
        DNS = ["127.0.0.1:5335"];
        DNSSEC = "allow-downgrade";
        Domains = ["~."];
        FallbackDNS = [];
        DNSOverTLS = "false";
      };
    };

    smartdns = {
      enable = true;
      bindPort = 5335;
      settings = {
        bind = [
          "127.0.0.1:5335"
          "[::1]:5335"
        ];
        cache-size = 8192;
        prefetch-domain = true;
        response-mode = "fastest-response";
        force-no-CNAME = true;

        server-https = [
          # Prefer censorship-resistant public resolvers.
          "https://cloudflare-dns.com/dns-query -host-ip 1.1.1.1"
          "https://dns.google/dns-query -host-ip 8.8.8.8"

          # Keep DNS usable when the primary DoH endpoints are unreachable.
          "https://dns.alidns.com/dns-query -host-ip 223.5.5.5 -fallback"
          "https://doh.pub/dns-query -host-ip 1.12.12.12 -fallback"
        ];
      };
    };

    openssh = {
      enable = true;
      allowSFTP = true;
      settings = {
        X11Forwarding = true;
        PermitRootLogin = "no";
        PasswordAuthentication = false;
      };
    };

    sshd.enable = true;

    printing = {
      enable = true;
      drivers = [pkgs.epson-escpr];
    };

    postgresql.enable = false;
  };
  systemd.services.v2raya = {
    # Keep the service available for manual use without starting it at boot.
    wantedBy = lib.mkForce [];
    # The manager stops its core before systemd signals remaining processes.
    serviceConfig.KillMode = "mixed";

    # Preserve Tailscale's physical-network bypass mark. Redirecting its relay
    # sockets into v2rayA loses that mark and routes them through the exit node,
    # making relay fallback depend on the tunnel it is supposed to recover.
    # The hook runs after every transparent-proxy rule rebuild, including boot.
    environment.V2RAYA_TRANSPARENT_HOOK = pkgs.writeShellScript "v2raya-tailscale-bypass" ''
      set -eu
      for arg in "$@"; do
        if [ "$arg" = "--stage=post-start" ]; then
          for iptables in ${pkgs.iptables}/bin/iptables ${pkgs.iptables}/bin/ip6tables; do
            for table in nat mangle; do
              if "$iptables" -w 5 -t "$table" -S TP_RULE >/dev/null 2>&1; then
                "$iptables" -w 5 -t "$table" -C TP_RULE \
                  -m mark --mark 0x80000/0xff0000 \
                  -m comment --comment tailscale-transport-bypass -j RETURN 2>/dev/null ||
                  "$iptables" -w 5 -t "$table" -I TP_RULE 1 \
                    -m mark --mark 0x80000/0xff0000 \
                    -m comment --comment tailscale-transport-bypass -j RETURN
              fi
            done
          done
        fi
      done
    '';
  };
}
