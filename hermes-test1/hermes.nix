{ config, pkgs, hermes-agent, lib, inputs, ... }:
{
  services.hermes-agent = {
    enable = true;
    container.enable = true;
    settings = {
      model = { 
        default = "gemma4";
        provider = "custom";
        base_url = "http://10.0.60.5:11434/v1";
      };  
    };
    environmentFiles = [ ];
    addToSystemPackages = true;
  };

  services.tailscale = {
    enable = true;
  };

  systemd.services.tailscaled.serviceConfig.Environment = [ 
    "TS_DEBUG_FIREWALL_MODE=nftables" 
  ];

  networking = {
    nftables.enable = true;
    firewall = {
     trustedInterfaces = [ config.services.tailscale.interfaceName ];
     allowedUDPPortRanges = [ config.services.tailscale.port ];
    };
  };


  environment.systemPackages = with pkgs; [
    python313
    uv
    lsof
    net-tools
    playwright
    chromium
    flatpak
    nodejs_24
    tigervnc
    links2
    (pkgs.writeShellScriptBin "docker-compose" ''
      exec ${pkgs.podman-compose}/bin/podman-compose "$@"
    '')
    pnpm
  ];


}
