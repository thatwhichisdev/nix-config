{ inputs, ... }:
{
  # Use the upstream module instead of the one now included in nixpkgs.
  disabledModules = [ "services/system/bootvine.nix" ];
  imports = [ inputs.bootvine.nixosModules.default ];

  services.bootvine.enable = true;
}
