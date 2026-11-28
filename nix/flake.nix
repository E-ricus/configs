{
  description = "E-ric's nix configurations — dendritic flake-parts modules";

  outputs = {self, ...} @ args: let
    inputs =
      ((import ./.tack) {overrides = args.tackOverrides or {};})
      // {inherit self;};
  in
    inputs.flake-parts.lib.mkFlake {inherit inputs;}
    (inputs.import-tree ./modules);
}
