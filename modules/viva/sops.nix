{ inputs, pkgs, ... }:
{
  home-manager.users.thatwhichisapple =
    { config, ... }:
    {
      imports = [ inputs.sops-nix.homeManagerModules.sops ];

      home.packages = [
        pkgs.age
        pkgs.sops
      ];

      sops = {
        defaultSopsFile = ../../secrets/viva.yaml;
        age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
      };
    };
}
