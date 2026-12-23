# nix-darwin only writes the user-level system.defaults for primaryUser; this replays the same script for other accounts
{ config, lib, ... }:
let
  primary = config.system.primaryUser;
  script = config.system.activationScripts.userDefaults.text;
  forUser =
    user:
    let
      text =
        lib.replaceStrings
          [
            "-- ${primary})"
            "--user=${primary} "
            "-qu ${primary} "
          ]
          [
            "-- ${user})"
            "--user=${user} "
            "-qu ${user} "
          ]
          script;
    in
    ''
      if id -u -- ${user} >/dev/null 2>&1; then
        echo >&2 "user defaults for ${user}..."
        ${text}
      else
        echo >&2 "skipping user defaults for ${user}: no such account yet"
      fi
    '';
in
{
  options.system.defaultsUsers = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Accounts besides system.primaryUser that also get the user-level system.defaults.";
  };

  config.system.activationScripts.postActivation.text = lib.mkAfter (
    lib.concatMapStrings forUser config.system.defaultsUsers
  );
}
