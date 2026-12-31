{ config, lib, pkgs, ... }:
let
  cfg = config.virtuaverse;
  packages = import ./packages.nix {
    inherit pkgs;
    sddmTheme = cfg.sddm.theme;
  };
in {
  imports = [
    (lib.mkAliasOptionModule [ "virtuaverse" "desktop" "enable" ] [ "virtuaverse" "enable" ])
  ];

  options.virtuaverse = {
    enable = lib.mkEnableOption "the i3 X11 session";
    sddm.enable = lib.mkEnableOption "SDDM with the VirtuaVerse Qt 6 theme";
    sddm.theme = lib.mkOption {
      type = lib.types.path;
      default = ../sddm;
      description = "SDDM theme directory, also available without enabling SDDM.";
    };
    grub.enable = lib.mkEnableOption "VirtuaVerse styling for an existing GRUB setup";
    grub.theme = lib.mkOption {
      type = lib.types.path;
      default = packages.grub-theme;
      description = "GRUB theme directory, also available without selecting it as the default.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.xserver.enable = true;
      services.xserver.windowManager.i3.enable = true;
      services.udev.packages = [ pkgs.brightnessctl ];
      fonts.fontconfig.allowBitmaps = lib.mkDefault true;
    })
    (lib.mkIf cfg.sddm.enable {
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = lib.mkDefault (!config.services.xserver.enable);
        theme = "virtuaverse";
      };
      environment.systemPackages = [ packages.sddm-theme ];
    })
    (lib.mkIf cfg.grub.enable {
      assertions = [{
        assertion = config.boot.loader.grub.enable;
        message = "Enable and configure GRUB before enabling virtuaverse.grub.";
      }];
      boot.loader.grub.theme = cfg.grub.theme;
    })
  ];
}
