# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./nixos-desktop-hardware-configuration.nix
    ../common/libvirt-cloud-hypervisor.nix
    ../common/memory-pressure.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.initrd.systemd.enable = true;
  boot.kernelParams = [
    "zswap.enabled=1" # keep the existing disk-backed compressed swap
    "zswap.compressor=lz4" # compression algorithm
    "zswap.max_pool_percent=20" # maximum percentage of RAM that zswap is allowed to use
    "zswap.shrinker_enabled=1" # whether to shrink the pool proactively on high memory pressure
  ];

  networking.hostName = "nixos-desktop"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = false;
  networking.useDHCP = false;

  networking.vlans = {
    vlan20 = {
      id = 20;
      interface = "enp1s0";
    };
    vlan100 = {
      id = 100;
      interface = "enp1s0";
    };
    vlan110 = {
      id = 110;
      interface = "enp1s0";
    };
  };
  networking.interfaces.vlan20 = {
    ipv4.addresses = [
      {
        address = "192.168.20.111";
        prefixLength = 24;
      }
    ];
  };
  networking.interfaces.vlan100 = {
    ipv4.addresses = [
      {
        address = "172.16.10.11";
        prefixLength = 24;
      }
    ];
    ipv6.addresses = [
      {
        address = "2401:2d60:3:144:172:16:10:11";
        prefixLength = 64;
      }
    ];
  };
  networking.interfaces.vlan110 = {
    ipv4.addresses = [
      {
        address = "172.20.0.111";
        prefixLength = 24;
      }
    ];
  };
  networking.defaultGateway = "172.16.10.1";
  networking.defaultGateway6 = "2401:2d60:3:144::1";
  networking.nameservers = [ "172.16.10.254" ];

  # Bluetooth
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.blueman.enable = true;

  # Sound
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "ja_JP.UTF-8";
    LC_IDENTIFICATION = "ja_JP.UTF-8";
    LC_MEASUREMENT = "ja_JP.UTF-8";
    LC_MONETARY = "ja_JP.UTF-8";
    LC_NAME = "ja_JP.UTF-8";
    LC_NUMERIC = "ja_JP.UTF-8";
    LC_PAPER = "ja_JP.UTF-8";
    LC_TELEPHONE = "ja_JP.UTF-8";
    LC_TIME = "ja_JP.UTF-8";
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  programs.hyprland = {
    enable = true;
    # set the flake package
    package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    # make sure to also set the portal package, so that they are in sync
    portalPackage =
      inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
    withUWSM = true;
    xwayland.enable = true;
  };

  # Favor interactive users during reclaim. This is not a hard RAM reserve.
  systemd.slices.user.sliceConfig.MemoryLow = "1G";

  # UWSM starts Hyprland under session.slice.
  systemd.user.slices.session.sliceConfig.MemoryLow = "768M";
  systemd.user.slices.session-graphical.sliceConfig.MemoryLow = "256M";

  # earlyoom matches /proc/PID/comm (truncated to 15 bytes).
  # Discourage killing the compositor and terminal, rather than ignoring them.
  services.earlyoom.extraArgs = [
    "--avoid"
    "^(Hyprland|wezterm-gui|wezterm-mux-ser)$"
  ];

  programs.zsh.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kashu = {
    isNormalUser = true;
    description = "kashu";
    linger = true;
    extraGroups = [
      "wheel"
      "docker"
      "clab_admins"
    ];
    packages = with pkgs; [ ];
    shell = pkgs.zsh;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
  ];

  # Required for Home Manager with useUserPackages and xdg-desktop-portal
  environment.pathsToLink = [
    "/share/applications"
    "/share/xdg-desktop-portal"
  ];

  # Flakes
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Nix-ld for such as VSCode
  programs.nix-ld.enable = true;

  # Docker
  virtualisation.docker.enable = true;

  # libvirt
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # Nix Storage Optimization
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 60d";
  };

  fileSystems."/mnt/dev" = {
    device = "172.20.0.10:/mnt/dev-data/dev";
    fsType = "nfs4";
  };

  services.udisks2.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
    };
    ports = [ 56756 ];
  };
  programs.mosh.enable = true;

  networking.firewall.interfaces.vlan100.allowedTCPPorts = [
    config.home-manager.users.kashu.services.orca.port
  ];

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
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

}
