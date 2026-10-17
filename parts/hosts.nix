# NixOS host configurations.
{inputs, ...}: let
  lib = import ../lib/mkHost.nix {inherit inputs;};
  #overlays = [ inputs.stm32cubeide.overlays.default ];
in {
  flake.nixosConfigurations = {
    tuna = lib.mkHost {
      hostname = "tuna";
      hostPath = "tuna";
      extraModules = [
        #../modules/programs/virtualization TODO fix
      ];
    };
  };
}
