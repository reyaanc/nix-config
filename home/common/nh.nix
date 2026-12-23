{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.rebuild;
  inherit (cfg) checkout;
  nh = if pkgs.stdenv.hostPlatform.isDarwin then "nh darwin" else "nh os";
  overrides = lib.concatStrings (
    lib.mapAttrsToList (input: path: " --override-input ${input} ${path}") cfg.overrides
  );
in
{
  options.rebuild = {
    checkout = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/Personal/nix-config";
      description = "Local clone of nix-config that dotfiles link into and update pulls.";
    };
    flake = lib.mkOption {
      type = lib.types.str;
      default = cfg.checkout;
    };
    host = lib.mkOption { type = lib.types.str; };
    overrides = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
    };
    updateInputs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    };
  };

  config = {
    programs.nh = {
      enable = true;
      inherit (cfg) flake;
    };

    programs.fish.interactiveShellInit = lib.mkAfter ''
      if set -l deployed (${
        if pkgs.stdenv.hostPlatform.isDarwin then "darwin-version" else "nixos-version"
      } --configuration-revision 2>/dev/null)
          and set -l ahead (git -C ${checkout} rev-list --count (string replace -- -dirty "" $deployed)..HEAD 2>/dev/null)
          and test $ahead -gt 0
        set -l commits commits
        test $ahead -eq 1; and set commits commit
        set_color $theme_yellow
        echo -n "nix-config has $ahead $commits that aren't applied yet"
        set_color $theme_comment
        echo " · run rebuild to apply"
        set_color normal
      end
    '';

    home.packages = [
      (pkgs.writeShellScriptBin "rebuild" ''
        exec ${nh} switch ${cfg.flake} -H ${cfg.host} "$@" --${overrides}
      '')
      (pkgs.writeShellScriptBin "rollback" (
        if pkgs.stdenv.hostPlatform.isDarwin then
          "exec sudo darwin-rebuild --rollback"
        else
          "exec sudo nixos-rebuild switch --rollback"
      ))
      (pkgs.writeShellScriptBin "update" (
        ''
          set -e
          git -C ${checkout} pull --ff-only
        ''
        + lib.optionalString (cfg.updateInputs != [ ]) ''
          nix flake update ${lib.concatStringsSep " " cfg.updateInputs} --flake ${cfg.flake}
        ''
        + ''
          exec rebuild "$@"
        ''
      ))
    ];
  };
}
