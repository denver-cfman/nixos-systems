{ config, pkgs, disko, ... }:

{

  #isoImage.squashfsCompression = "zstd -Xcompression-level 1";

  imports =
    [
      ./hardware-configuration.nix
      ./msdos_disko.nix
    ];

  # Compress inactive memory in RAM to reduce disk swap wear on older hardware
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # Cap journald disk usage so logs cannot fill the root partition over time
  services.journald.extraConfig = ''
    SystemMaxUse=200M
    MaxRetentionSec=1month
  '';

  # Automatically reboot 10 seconds after an unexpected kernel panic
  boot.kernel.sysctl = {
    "kernel.panic" = 10;
  };

  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
    randomizedDelaySec = "5min";
  };

  # Pure BIOS/MBR GRUB setup for /dev/sda (no EFI flags or nodev)
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    efiSupport = false;
    efiInstallAsRemovable = false;
    forcei686 = false;
    timeout = 2; # Short timeout so headless reboots proceed quickly without keyboard input
  };

  # Remove "quiet" and serial console redirection so early kernel output stays visible on tty1
  boot.kernelParams = [
    "loglevel=6"
    "console=tty1"
  ];

  networking = {
    hostName = "old-mac-mini";
    nftables.enable = true;
    networkmanager = {
      enable = true;
    };
    firewall = {
     enable = false;
     #trustedInterfaces = [ config.services.tailscale.interfaceName ];
     allowedTCPPorts = [ 22 ];
     #allowedUDPPortRanges = [ config.services.tailscale.port ];
   };
  };

  #services.tailscale = {
  #  enable = true;
  #};

  systemd.services.tailscaled.serviceConfig.Environment = [ 
    "TS_DEBUG_FIREWALL_MODE=nftables" 
  ];

  systemd.network.wait-online.enable = false; 
  boot.initrd.systemd.network.wait-online.enable = false;

  time.timeZone = "America/Denver";

  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  users.users.giezac = {
    isNormalUser = true;
    description = "giezac";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
      oh-my-zsh 
    ];
    password = "changeme";
    openssh.authorizedKeys.keys = [
        "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCZawwmpdesq0ZvtXTdPekpjK3OYiPONrKO0no625FqYG8A8fZY++cxjG4my6HgmoaBrZiWvRJTa0WfTfw9Tzx9xt/FKrCB4bk9G33WP+RJNF7AEo3wkGGBLHzxp9bnhzzxdJOQCV67DRDxQNjMiR5S/bkSU+QYPDq+MLLx8mFz8lfzOSThVgDLjOj7lsRAJcrFDawsjZYHjsVBdDfCkjXGPKT7/c90k0BOvOjnOZ4vEn1w2s/Neq0rDTJYDUSmu9SzW/+WkM1rZa4GS5QGFMJVrI1Ow3X8tiUYpAp1oa0MyIpRkpuP39W+I6qaRBW4/+lyJYWsLP09hU7K2wT6OGap forGitHub"
    ];
  };

  users.users.root.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPmNXnRi9A/6hQL0wxpyti2Qo+Sd8LZt0uLu/hSJ91tH root@R210ii"
  ];


  virtualisation.containers = {
    enable = true;
    registries.search = [ "docker.io" ];
  };

  virtualisation.podman = {
    enable = true;
    dockerCompat = true; # Aliases `docker` -> `podman`
    defaultNetwork.settings.dns_enabled = true; # Helps containers resolve each other by name
  };

  systemd.services."serial-getty@ttyS0".enable = true;

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  environment.systemPackages = with pkgs; [
    lsof
    net-tools
    links2
    vim
    wget
    htop
    btop
    s-tui
    iftop
    curl
    git
    fastfetch
    jq
    podman
    podman-desktop
    podman-compose
    (pkgs.writeShellScriptBin "docker-compose" ''
      exec ${pkgs.podman-compose}/bin/podman-compose "$@"
    '')
    screen
  ];

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    zlib
    glibc
  ];

  nixpkgs.config.permittedInsecurePackages = [
      "qtwebengine-5.15.19"
  ];

  services.openssh.enable = true;

  system.stateVersion = "26.11";

}
