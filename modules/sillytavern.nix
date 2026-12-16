{ config, ... }:
let
  lan = "192.168.100.0/24";
in
{
  services.sillytavern = {
    enable = true;
    port = 8000;
    # The packaged config lives under default/ in SillyTavern 1.19.1.
    configFile = "${config.services.sillytavern.package}/lib/node_modules/sillytavern/default/config.yaml";
  };

  systemd.services.sillytavern.environment = {
    SILLYTAVERN_BROWSERLAUNCH_ENABLED = "false";
    # The NixOS module passes --listen=1, which this version parses as false.
    SILLYTAVERN_LISTEN = "true";
    SILLYTAVERN_WHITELIST = builtins.toJSON [
      "127.0.0.1"
      "::1"
      lan
    ];
  };

  networking.firewall.extraCommands = ''
    iptables -w -A nixos-fw -i wlan0 -s ${lan} -p tcp --dport ${toString config.services.sillytavern.port} -j nixos-fw-accept
  '';
}
