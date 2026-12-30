{ config, pkgs, disko, ... }:

{

  #isoImage.squashfsCompression = "zstd -Xcompression-level 1";

  imports =
    [
      ./hardware-configuration.nix
      ./uefi_disko.nix
      #./hermes.nix
    ];

  boot.kernelParams = [
    "console=tty1"
    "console=ttyS0,115200n8"
    "quiet"
    "loglevel=3"
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  
    # Enable Legacy GRUB
    grub = {
      enable = false;
      #device = "/dev/sda"; # The actual disk, NOT a partition
      #forceInstall = true;
      #useOSProber = false; # Set to true only if dual booting
    };
  };

  networking = {
    hostName = "hermes-test1";
    nftables.enable = true;
    networkmanager = {
      enable = true;
    };

    firewall = {
     enable = false;
     trustedInterfaces = [ ];
     allowedTCPPorts = [ 22 9119 8787 ];
     allowedUDPPortRanges = [ ];
   };
  };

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


  systemd.tmpfiles.rules = [
    "d /etc/honcho 0755 root root - -"
    "d /var/lib/honcho-compose 0750 root root - -"
  ];

  environment.etc."honcho/docker-compose.override.yml".text = ''
    services:
      api:
        ports:
          - "0.0.0.0:8000:8000"
      mcp:
        ports:
          - "127.0.0.1:3000:3000"
      database:
        ports:
          - "127.0.0.1:5432:5432"
      redis:
        ports:
          - "127.0.0.1:6379:6379"
  '';

  systemd.services.honcho-compose = {
    description = "Honcho Podman Compose stack";
    after = [ "podman.service" "network-online.target" ];
    wants = [ "podman.service" "network-online.target" ];
    wantedBy = [ "multi-user.target" ];

    path = with pkgs; [ podman podman-compose ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = "/etc/honcho";
      EnvironmentFile = "-/run/secrets/honcho-compose.env";
      ExecStart = "${pkgs.podman-compose}/bin/podman-compose -f /etc/honcho/docker-compose.yml -f /etc/honcho/docker-compose.override.yml up -d --remove-orphans";
      ExecStop = "${pkgs.podman-compose}/bin/podman-compose -f /etc/honcho/docker-compose.yml -f /etc/honcho/docker-compose.override.yml down";
      TimeoutStartSec = "10m";
    };
  };


  services.qemuGuest.enable = true;
  systemd.services."serial-getty@ttyS0".enable = true;

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  environment.systemPackages = with pkgs; [
    vim
    wget
    htop
    btop
    iftop
    curl
    git
    fastfetch
    jq
    podman
    podman-desktop
    podman-compose
    screen
  ];

  services.xserver = {
    enable = true;
    desktopManager.xfce.enable = true;
  };

  # Optional: set Xfce as the default session in your display manager
  services.displayManager.defaultSession = "xfce";

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    zlib
    glibc
  ];

  nixpkgs.config.permittedInsecurePackages = [
      "qtwebengine-5.15.19"
  ];

  nix.gc = {
    automatic = true;
    randomizedDelaySec = "5min";
  };

  services.openssh.enable = true;

  system.stateVersion = "25.11";

}
