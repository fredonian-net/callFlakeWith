{
  inputs.callFlakeWith.url = "../../";
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  outputs =
    inputs:
    inputs.callFlakeWith inputs
      {
        systems = [
          "x86_64-linux"
          "aarch64-darwin"
        ];
      }
      (
        {
          callFlakeWith,
          systems,
          system,
          ...
        }:
        {
          callFlakeWith =
            (callFlakeWith.lib.extend (
              final: prev: {
                systems.flakeExposed = systems;
              }
            )).callFlakeWith;

          pkgs.${system} = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = false;
          };
        }
      );
}
