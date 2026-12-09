# callFlakeWith
A Flake that is __functor for dealing with system.

## Example usage:
```nix
{
  inputs.callFlakeWith.url = "github:fredonian-net/callFlakeWith";
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";

  outputs =
    inputs:
    inputs.callFlakeWith inputs       
    {
      # optional. defaults to lib.systems.flakeExposed
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    } 
    (
      {
        system,
        nixpkgs,
        ...
      }:
      let 
        pkgs = nixpkgs.legacyPackages;
      in 
      {
        packages.${system} = {
          cowsay = pkgs.cowsay;
          default = pkgs.hello;
        };
      }
    );
}
```

## Extending:
callFlakeWith exposes is internal as an extensible library in a similar fashion to nixpkgs.lib:
```nix
{
  myLib = callFlakeWith.lib.extend (final: prev: {
    your = "overrides here";
  });
}
```
Doing so is generally not advisable. 
See [./default.nix](./default.nix) for warnings.

> Or [./test-flake/vendor/flake.nix](./test-flake/vendor/flake.nix) for and example.

