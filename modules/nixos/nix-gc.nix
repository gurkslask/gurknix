{ config, lib, ... }:

let
  cfg = config.my.nixGc;
in
{
  options.my.nixGc = {
    retention = lib.mkOption {
      type = lib.types.str;
      default = "7d";
      description = "Hur gamla generationer får bli innan de tas bort (Nix tidsformat, t.ex. 7d eller 14d).";
    };
    time = lib.mkOption {
      type = lib.types.str;
      default = "03:30";
      description = "När städningen körs (systemd-kalender, t.ex. 03:30 eller weekly).";
    };
  };

  config = {
    nix.gc = {
      automatic = true;
      dates = cfg.time;
      options = "--delete-older-than ${cfg.retention}";
      persistent = true;              # körs vid uppstart om datorn var avstängd
      randomizedDelaySec = "20min";   # sprid ut I/O:n
    };

    # Hårdlänkar identiska filer i store: mindre disk, snabbare gc.
    nix.settings.auto-optimise-store = true;

    # Gamla generationer ska inte fylla bootmenyn/ESP.
    boot.loader.systemd-boot.configurationLimit = lib.mkDefault 10;
  };
}
