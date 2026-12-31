{ config, lib, pkgs, ... }:
let
  cfg = config.virtuaverse;
  files = builtins.fromJSON (builtins.readFile ../desktop.json);
in {
  options.virtuaverse = {
    enable = lib.mkEnableOption "the VirtuaVerse desktop dotfiles";
    bash.enable = lib.mkEnableOption "the VirtuaVerse Bash prompt and aliases";
    mpd.enable = lib.mkEnableOption "a local music daemon on port 6601";
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile = lib.mapAttrs (target: source: {
      source = ../. + "/${source}";
    }) files;
    home.packages = with pkgs; [
      i3 i3lock xss-lock networkmanagerapplet libpulseaudio
      polybarFull picom feh brightnessctl rofi kitty cava mpc
      font-misc-misc siji unifont
      (ncmpcpp.override { visualizerSupport = true; })
      nautilus gucharmap rhythmbox
      nerd-fonts.ubuntu-mono nerd-fonts.sauce-code-pro
      perl libnotify
    ];
    fonts.fontconfig.enable = true;

    programs.bash = lib.mkIf cfg.bash.enable {
      enable = true;
      initExtra = ''
        source ${../Bash/bashrc}
        source ${../Bash/bash_aliases}
      '';
    };

    services.mpd = lib.mkIf cfg.mpd.enable {
      enable = true;
      musicDirectory = "${config.home.homeDirectory}/Music";
      network.port = 6601;
      extraConfig = builtins.readFile ../mpd/outputs.conf;
    };
  };
}
