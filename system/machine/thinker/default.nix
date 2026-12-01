# Edit this configuration file to define what should be installed on
# your system.  Help is available in the default.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  utils,
  ...
}: let
  usb4Ssd = "/dev/disk/by-uuid/d28cc50a-aa14-41a8-9a40-60ff36f98ada";
  usb4SsdDeviceUnit = "${utils.escapeSystemdPath usb4Ssd}.device";
in {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./amd-graphics.nix
    ../../modules/hardware/laptop.nix
  ];
  boot = {
    loader = {
      # Bootloader.
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";
    };
  };

  # Avoid immediate s2idle resume caused by a phantom ACPI power-button event.
  # Lid wake remains enabled.
  systemd.tmpfiles.rules = [
    "w /sys/bus/acpi/devices/PNP0C0C:00/power/wakeup - - - - disabled"
  ];

  # Mount this SSD whenever it appears, without requiring it at boot.
  systemd.mounts = [
    {
      description = "USB4 SSD";
      what = usb4Ssd;
      where = "/ssd";
      type = "ext4";
      options = "nofail";
      wantedBy = [usb4SsdDeviceUnit];
      bindsTo = [usb4SsdDeviceUnit];
      # Detach disconnected mounts even while processes hold files open.
      mountConfig.LazyUnmount = true;
    }
    {
      description = "Repositories on USB4 SSD";
      what = "/ssd/repos";
      where = "/home/kosumi/repos";
      type = "none";
      options = "bind";
      wantedBy = ["ssd.mount"];
      requires = ["ssd.mount"];
      after = ["ssd.mount"];
      bindsTo = ["ssd.mount"];
      # A shell's working directory must not keep the old SSD bound here.
      mountConfig.LazyUnmount = true;
    }
  ];

  # hardware.graphics = {
  #   enable = true;
  #   extraPackages = with pkgs; [mesa mesa.drivers];
  # };

  networking = {
    hostName = "thinker"; # Define your hostname.
    hosts."100.83.176.86" = ["sciflow161.yuanwuzhi.io"];
    # wireless.enable = true;  # Enables wireless support via wpa_supplicant.

    # Configure network proxy if necessary
    # proxy.default = "http://user:password@proxy:port/";
    # proxy.noProxy = "127.0.0.1,localhost,internal.domain";

    networkmanager.enable = true;
    firewall.interfaces.tailscale0.allowedTCPPorts = [
      5900
      8000
    ];
    nftables = {
      enable = true;
      ruleset = ''
        table ip local_alias {
          chain output {
            type nat hook output priority dstnat; policy accept;
            ip daddr 192.168.3.161 dnat to 100.83.176.86
          }

          chain postrouting {
            type nat hook postrouting priority srcnat; policy accept;
            ip daddr 100.83.176.86 masquerade
          }
        }
      '';
    };
  };
  services = {
    earlyoom = {
      enable = true;
      freeMemThreshold = 10;
      freeMemKillThreshold = 5;
      # Act before the 30 GiB swap fills and the desktop starts thrashing.
      freeSwapThreshold = 50;
      freeSwapKillThreshold = 50;
      # Best-effort Kubernetes pods have high OOM scores even when tiny.
      # Reclaim memory from the largest resident process instead.
      extraArgs = ["--sort-by-rss"];
      reportInterval = 60;
    };

    k3s = {
      enable = true;
      role = "agent";
      serverAddr = "https://100.82.130.68:6443";
      tokenFile = "/etc/k3s.token";
      extraFlags = [
        "--node-ip=100.89.217.50"
        "--flannel-iface=tailscale0"
        "--with-node-id"
      ];
    };
    # Set your time zone.
    # time.timeZone = "America/Denver";

    # Select internationalisation properties.
    #  i18n.defaultLocale = "en_US.utf8";

    # Enable CUPS to print documents.
    printing.enable = true;

    # Enable sound with pipewire.
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;

      # use the example session manager (no others are packaged yet so this is enabled by default,
      # no need to redefine it in your config for now)
      #media-session.enable = true;
    };

    # fprintd = {
    #   enable = true;
    #   package = pkgs.fprintd-tod;
    #   tod = {
    #     enable = true;
    #     driver = pkgs.libfprint-2-tod1-vfs0090;
    #   };
    # };
  };
  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # services.xserver.videoDrivers = [ "amdgpu" ];

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kosumi = {
    isNormalUser = true;
    description = "kosumi";
    extraGroups = ["networkmanager" "wheel"];
    packages = with pkgs; [
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    #  vim # Do not forget to add an editor to edit default.nix! The Nano editor is also installed by default.
    #  wget
  ];

  virtualisation = {
    virtualbox.host = {
      enable = false;
      enableExtensionPack = false;
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man default.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.05"; # Did you read the comment?
}
