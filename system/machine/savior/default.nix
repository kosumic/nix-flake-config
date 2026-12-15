# Edit this configuration file to define what should be installed on
# your system.  Help is available in the default.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  lib,
  ...
}: let
  name = "savior";
in {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../modules/hardware/desktop.nix
  ];
  boot = {
    loader = {
      # Bootloader.
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot/efi";
    };
    # kernelModules = ["nouveau"];
    # kernelParams = [
    #   "nvidia-drm.fbdev=1"
    # ];
  };

  networking = {
    hostName = name; # Define your hostname.
    networkmanager.enable = true;
    # WayVNC and Sunshine streaming. Keep Sunshine's admin UI local.
    firewall.interfaces.tailscale0 = {
      allowedTCPPorts = [5900 47984 47989 48010];
      allowedUDPPorts = [47998 47999 48000 48002 48010];
    };
  };
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  virtualisation = {
    # virtualbox.host = {
    #   enable = true;
    #   enableExtensionPack = true;
    # };
  };
  hardware = {
    nvidia = {
      # Optionally, you may need to select the appropriate driver version for your specific GPU.
      package = config.boot.kernelPackages.nvidiaPackages.stable;
      modesetting.enable = true;
      powerManagement.enable = false;
      open = !true;
    };
    nvidia-container-toolkit = {
      enable = true;
      mount-nvidia-executables = true;
    };
    graphics = {
      enable = true;
      # extraPackages = with pkgs; [mesa mesa.drivers];
    };
  };
  services = {
    # Moonlight connects by Tailscale name, so Sunshine doesn't need LAN discovery.
    avahi.enable = false;
    sunshine = {
      enable = true;
      package = pkgs.sunshine.override {cudaSupport = true;};
      settings = {
        capture = "wlr";
        origin_web_ui_allowed = "pc";
      };
    };

    k3s = {
      enable = true;
      role = "agent";
      serverAddr = "https://100.82.130.68:6443";
      tokenFile = "/etc/k3s.token";
      containerdConfigTemplate = ''
        {{ template "base" . }}

        [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.nvidia]
          privileged_without_host_devices = false
          runtime_engine = ""
          runtime_root = ""
          runtime_type = "io.containerd.runc.v2"
      '';
      extraFlags = [
        "--node-ip=100.124.90.107"
        "--flannel-iface=tailscale0"
        "--with-node-id"
      ];
    };
    xserver.videoDrivers = ["nvidia"];

    # Enable CUPS to print documents.
    printing.enable = true;

    pipewire = {
      enable = true;
      audio.enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;

      wireplumber.enable = true;
    };
  };

  # Keep V2Ray memory growth from exhausting the host and its Kubernetes workloads.
  systemd.services.v2raya.serviceConfig = {
    MemoryHigh = "768M";
    MemoryMax = "1G";
    MemorySwapMax = 0;
    OOMPolicy = "kill";
    RestartSec = "5s";
  };

  systemd.tmpfiles.rules = [
    "d /run/nvidia/driver-root 0755 root root -"
    "L+ /run/nvidia/driver-root/bin - - - - /host/run/current-system/sw/bin"
    "L+ /run/nvidia/driver-root/lib64 - - - - /host/run/opengl-driver/lib"
  ];

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kosumi = {
    isNormalUser = true;
    description = "kosumi";
    extraGroups = ["networkmanager" "wheel"];
    packages = with pkgs; [
      #  thunderbird
    ];
  };

  # Allow unfree packages
  nixpkgs.config = {
    allowUnfree = true;
    allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) ["cuda_cccl" "cuda_cudart" "cuda_nvcc" "libcublas" "nvidia-settings" "nvidia-x11"];
    nvidia.acceptLicense = true;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    #  vim # Do not forget to add an editor to edit default.nix! The Nano editor is also installed by default.
    #  wget
  ];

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
