{
  inputs.callFlakeWith.url = "../../";
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  outputs =
    inputs:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    (
      inputs.callFlakeWith inputs { inherit systems; } (
        {
          callFlakeWith,
          systems,
          system,
          ...
        }:
        {

          pkgs.${system} = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = false;
          };
        }
      )
      // {
        callFlakeWith =
          (inputs.callFlakeWith.lib.extend (
            final: prev: {
              systems.flakeExposed = systems;
            }
          )).callFlakeWith;
      }
    );
}
