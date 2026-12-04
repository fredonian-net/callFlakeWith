{
  description = "A Flake that is __functor for dealing with system.";

  outputs = { self }: {
    lib = import ./.;
    __functor = _: self.lib.callFlakeWith;
  };
}
