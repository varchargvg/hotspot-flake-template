{ pkgs, ... }:
{
  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ "/etc/nixos-secrets/hotspot.env" ];
    profiles.virtual-hotspot = {
      connection = {
        id = "Virtual-Hotspot";
        type = "wifi";
        interface-name = "ap0";
        autoconnect = "false";
      };
      wifi = {
        mode = "ap";
        ssid = "nixos_router";
        band = "bg";
        channel = "6";
      };
      wifi-security = {
        key-mgmt = "wpa-psk";
        psk = "$HOTSPOT_PSK";
      };
      ipv4.method = "shared";
      ipv6.method = "ignore";
    };
  };

  networking.firewall.checkReversePath = "loose";
  networking.firewall.interfaces."ap0" = {
    allowedUDPPorts = [ 53 67 ];
    allowedTCPPorts = [ 53 ];
  };

  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "hotspot-start";
      runtimeInputs = with pkgs; [ iw iproute2 networkmanager iptables gawk gnugrep coreutils procps ];
      text = builtins.readFile ./hotspot-start.sh;
    })
    (pkgs.writeShellScriptBin "hotspot-stop" ''
      ${pkgs.networkmanager}/bin/nmcli connection down Virtual-Hotspot || true
      ${pkgs.iw}/bin/iw dev ap0 del || true
    '')
  ];
}
