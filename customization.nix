{ lib }:
let
  inherit (builtins)
    attrNames
    isFunction
    functionArgs
    intersectAttrs
    all
    attrValues
    head
    filter
    length
    elemAt
    concatStringsSep
    unsafeGetAttrPos
    mapAttrs
    isAttrs
    zipAttrsWith
    hasAttr
    any
    foldl'
    listToAttrs
    concatMap
    warn
    trace
    ;
  inherit (lib.trivial)
    pipe
    ;
  inherit (lib.strings)
    levenshteinAtMost
    levenshtein
    ;
  inherit (lib.lists)
    sortOn
    take
    ;
  inherit (lib.systems)
    flakeExposed
    ;
  inherit (lib.attrsets)
    genAttrs
    ;
in
{
  callFlakeWith =
    let
      makeErrorMessage =
        autoArgs: fn: args: fargs: unpassedArgs:
        let
          # The first missing arg
          arg = head (
            # Filter out the default args. We did a similar computation in the
            # happy path, but we're okay recomputing it in an error case
            filter (name: !fargs.${name}) (attrNames unpassedArgs)
          );
          # Get a list of suggested argument names for a given missing one
          getSuggestions =
            arg:
            pipe (autoArgs // args) [
              attrNames
              # Only use ones that are at most 2 edits away. While more would work,
              # levenshteinAtMost is only fast for 2 or less.
              (filter (levenshteinAtMost 2 arg))
              # Put strings with shorter distance first
              (sortOn (levenshtein arg))
              # Only take the first couple results
              (take 3)
              # Quote all entries
              (map (x: "\"" + x + "\""))
            ];

          prettySuggestions =
            suggestions:
            if suggestions == [ ] then
              ""
            else if length suggestions == 1 then
              ", did you mean ${elemAt suggestions 0}?"
            else
              ", did you mean ${concatStringsSep ", " (lib.init suggestions)} or ${lib.last suggestions}?";

          loc = unsafeGetAttrPos arg fargs;
          loc' = if loc != null then loc.file + ":" + toString loc.line else "<unknown location>";
        in
        "lib.customization.callPackageWith: Function called without required argument \"${arg}\" at ${loc'}${prettySuggestions (getSuggestions arg)}";
    in
    flakeInputs: args: fn:
    let
      # add in our magic non-flake inputs
      autoArgs = {
        systems = flakeExposed;
        system = null; # place holder so unpassedArgs doesn't get mad
      }
      // flakeInputs; # TODO systems could be clobbered

      f = if isFunction fn then fn else import fn;
      fargs = functionArgs f;

      # All arguments that will be passed to the function
      # This includes automatic ones and ones passed explicitly
      allArgs = intersectAttrs fargs autoArgs // args;

      # arguments that weren't passed automatically to the function
      unpassedArgs = removeAttrs fargs (attrNames allArgs);
    in
    # if nonempty, check if the function has defaults for those other args
    if unpassedArgs == { } || all (value: value) (attrValues unpassedArgs) then

      let
        mapAllArgsToSystem =
          system:
          (mapAttrs (
            _: arg:
            if isAttrs arg then
              mapAttrs (
                name: value:
                if isAttrs value then if hasAttr system value then value.${system} else value else value
              ) arg
            else
              arg
          ) allArgs)
          // {
            inherit system; # expose system to flake function
          };

        perSystemOutput = map (system: f (mapAllArgsToSystem system)) (allArgs.systems or autoArgs.systems);
      in

      zipAttrsWith (
        topName: topValues:

        # happy path merge attrs
        if all isAttrs topValues then
          listToAttrs (
            concatMap (
              secondValue:
              let
                names = attrNames secondValue;
                _ =
                  if length names == 1 then
                    null
                  else
                    warn "callFlakeWith expected a single system.\nInstead it saw: ${topName}.[ ${concatStringsSep " " names} ]" null;
              in
              map (name: {
                inherit name;
                value = secondValue.${name};
              }) names
            ) topValues
          )

        # crush duplicates
        else
          let
            value = head topValues;
          in
          if all isFunction topValues then
            warn "callFlakeWith crushed a function at ${topName}." (trace value value)
          else
            warn "callFlakeWith is crushing values at ${topName}." (
              foldl' (
                acc: elem:
                if acc == elem then acc else abort "callFlakeWith encountered uncrushable values at ${topName}"
              ) value topValues
            )
      ) perSystemOutput

    else
      # Only show the error for the first missing argument
      # This needs to be an abort so it can't be caught with `builtins.tryEval`,
      # which is used by nix-env and ofborg to filter out packages that don't evaluate.
      # This way we're forced to fix such errors in Nixpkgs,
      # which is especially relevant with allowAliases = false
      abort (makeErrorMessage autoArgs fn args fargs unpassedArgs);
}
