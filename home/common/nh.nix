{ config, lib, pkgs, ... }:
let
  cfg = config.rebuild;
  checkout = "${config.home.homeDirectory}/Personal/nix-config";
  nh = if pkgs.stdenv.hostPlatform.isDarwin then "nh darwin" else "nh os";
  overrides = lib.concatStrings (lib.mapAttrsToList (input: path: " --override-input ${input} ${path}") cfg.overrides);
in
{
  options.rebuild = {
    flake = lib.mkOption {
      type = lib.types.str;
      default = checkout;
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
      if set -l deployed (${if pkgs.stdenv.hostPlatform.isDarwin then "darwin-version" else "nixos-version"} --configuration-revision 2>/dev/null)
          and set -l ahead (git -C ${checkout} rev-list --count (string replace -- -dirty "" $deployed)..HEAD 2>/dev/null)
          and test $ahead -gt 0
        set_color $theme_yellow
        echo -n 
        set_color -b $theme_yellow $theme_bgDark
        echo -n " nix-config +$ahead"
        set_color normal
        set_color $theme_yellow
        echo -n 
        set_color $theme_comment
        echo " run rebuild"
        set_color normal
      end
    '';

    home.packages = [
      (pkgs.writeShellScriptBin "rebuild" ''
        exec ${nh} switch ${cfg.flake} -H ${cfg.host} "$@" --${overrides}
      '')
      (pkgs.writeShellScriptBin "rollback" (
        if pkgs.stdenv.hostPlatform.isDarwin then "exec sudo darwin-rebuild --rollback" else "exec sudo nixos-rebuild switch --rollback"
      ))
      (pkgs.writeShellScriptBin "update" (''
        set -e
        git -C ${checkout} pull --ff-only
      '' + lib.optionalString (cfg.updateInputs != [ ]) ''
        nix flake update ${lib.concatStringsSep " " cfg.updateInputs} --flake ${cfg.flake}
      '' + ''
        exec rebuild "$@"
      ''))
    ];
  };
}
