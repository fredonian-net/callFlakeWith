{
  inputs.vendor.url = "path:vendor";
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";

  outputs =
    inputs:
    inputs.vendor.callFlakeWith inputs { } (
      {
        system,
        vendor,
        nixpkgs,
        ...
      }:
      let
        vpkgs = vendor.pkgs;
        npkgs = nixpkgs.legacyPackages;
      in
      {
        test-slow = "wrong way to add static";
        inherit system; # TODO only throws if evaluated...
        packages.${system} = {
          cowsay = vpkgs.cowsay;
          default = npkgs.hello;
        };
      }
    )
    // {
      test-fast = "right way to do static";
    };
}
