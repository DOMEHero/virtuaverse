# VirtuaVerse

An i3 desktop on X11 with Polybar, Rofi, Kitty, Bash, CAVA, ncmpcpp and the original pixel wallpaper. The Qt 6 SDDM login and GRUB menu can each be installed independently.

![Original i3 desktop](<images/ncmpcpp+cava+neofetch+polybar+toilet+kitty vfin.png>)

The screenshot shows the original four-terminal layout.

![GRUB](images/Grub.JPG)

## NixOS and Home Manager

Add VirtuaVerse to your system flake. The `modifications` branch contains the
Nix modules. You can use it directly from GitHub without a local checkout.

```nix
inputs.virtuaverse = {
  url = "github:DOMEHero/virtuaverse/modifications";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

The NixOS module enables the i3 session. The Home Manager module installs
the desktop programs and dotfiles for each user. With `nixpkgs` and
`home-manager` already in your flake inputs, merge the following into your
outputs. Keep your existing host modules and replace `my-host` and `alice`.
Include the Home Manager NixOS module only once.

```nix
outputs = { nixpkgs, home-manager, virtuaverse, ... }: {
  nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
    modules = [
      ./configuration.nix
      home-manager.nixosModules.home-manager
      virtuaverse.nixosModules.default
      {
        virtuaverse.enable = true;
        # Optional system themes
        # virtuaverse.sddm.enable = true;
        # virtuaverse.grub.enable = true;

        home-manager.users.alice = {
          imports = [ virtuaverse.homeManagerModules.default ];
          virtuaverse.enable = true;
          # Optional prompt and local music service
          # virtuaverse.bash.enable = true;
          # virtuaverse.mpd.enable = true;
        };
      }
    ];
  };
};
```

All switches default to off. Existing configurations can keep using
`virtuaverse.desktop.enable` as an alias for the NixOS `virtuaverse.enable`.
For standalone Home Manager, put the contents of `home-manager.users.alice`
in the user's profile. Without flakes, import `nix/nixos.nix` and
`nix/home.nix` directly in the corresponding configurations.

For themes alone, enable the relevant NixOS switch or use the flake's
`packages.<system>.grub-theme` and `packages.<system>.sddm-theme` outputs
on `x86_64-linux` and `aarch64-linux`. GRUB's `theme.txt` is at the package
root. The SDDM theme lives under `share/sddm/themes/virtuaverse`.
The NixOS module also exposes `config.virtuaverse.grub.theme` and
`config.virtuaverse.sddm.theme` without enabling either theme.

- Enable the GRUB theme only on a host already configured to boot through GRUB. Keep the host's disk and EFI settings. Disable any other GRUB theme module.
- Use one display manager and one SDDM theme selection. Replace any existing `services.displayManager.sddm.theme` assignment when enabling this one.
- Home Manager owns the targets in [desktop.json](desktop.json). Move existing files aside and remove competing config generators for those targets before activation. Bash and MPD integrate with the corresponding Home Manager programs and services.
- Build with `sudo nixos-rebuild build --flake /etc/nixos#HOST`. After checking the build, use `sudo nixos-rebuild switch --flake /etc/nixos#HOST`. To pull a newer revision, run `nix flake update virtuaverse` from your system flake directory.

## Other Linux distributions

Run the Python 3 installer from this checkout. Install the packages with your distribution's package manager first. These examples assume i3 4.22 or later on X11 with PulseAudio or PipeWire's PulseAudio compatibility service.

### Arch Linux

```sh
sudo pacman -S --needed python xorg-server i3-wm i3lock xss-lock picom feh network-manager-applet \
  libpulse polybar brightnessctl rofi kitty cava ncmpcpp mpd \
  mpc xorg-fonts-misc \
  firefox nautilus gucharmap rhythmbox perl libnotify \
  ttf-ubuntu-mono-nerd ttf-sourcecodepro-nerd
```

### Debian 13

```sh
sudo apt install python3 xserver-xorg i3-wm i3lock xss-lock picom feh network-manager-applet \
  pulseaudio-utils polybar brightnessctl rofi kitty cava ncmpcpp mpd \
  mpc xfonts-base \
  firefox-esr nautilus gucharmap rhythmbox perl libnotify-bin fonts-unifont
```

Install [UbuntuMono and SourceCodePro Nerd Fonts](https://www.nerdfonts.com/font-downloads) for Polybar and Rofi. Use Polybar with i3, PulseAudio and MPD support and ncmpcpp with visualizer support.

### Desktop

The panels use the original 10 px Fixed and [Siji](https://github.com/stark/siji) bitmap fonts. On other distributions install Siji and enable bitmap fonts in Fontconfig. Check that `fc-match 'Fixed:pixelsize=10'` and `fc-match 'Siji:pixelsize=10'` resolve to those families. Home Manager installs both fonts and the NixOS desktop module enables bitmaps by default.

Run as the desktop user. Omit `--bash` to keep your shell setup or `--mpd` to use an existing MPD service. The installer copies individual files under `$XDG_CONFIG_HOME` (default `~/.config`), backs up changed files beside them as `*.bak-*`, and refuses to overwrite symlink targets. Repeat the command to update.

```sh
python3 install.py desktop --bash --mpd --dry-run
python3 install.py desktop --bash --mpd
```

The optional music setup uses `~/Music`, localhost port 6601 and the FIFO in [mpd/outputs.conf](mpd/outputs.conf). Start the user daemon with `systemctl --user enable --now mpd.service` where available, or run `mpd "${XDG_CONFIG_HOME:-$HOME/.config}/mpd/mpd.conf"` directly. Restart an already running user daemon after updating its config.

### System themes

Use these flags for an existing Qt 6 SDDM and GRUB installation. Either flag can be used alone. Preview the login screen first with `sddm-greeter-qt6 --test-mode --theme "$PWD/sddm"`.

```sh
python3 install.py system --sddm --grub --dry-run
sudo python3 install.py system --sddm --grub
```

SDDM loads the theme from `/usr/share/sddm/themes/virtuaverse`. The installer selects it in `/etc/sddm.conf.d/90-virtuaverse.conf`. A conflicting `Current=` in `/etc/sddm.conf` takes precedence.

The installer sets `GRUB_THEME` in `/etc/default/grub` and copies the theme to the detected GRUB directory. Specify `--grub-dir grub` or `--grub-dir grub2` if both exist. Regenerate the menu using your distro's command, for example `sudo update-grub` on Debian or `sudo grub-mkconfig -o /boot/grub/grub.cfg` on Arch. A hidden menu or console-only output can hide the theme.

For packaging, `python3 install.py system --sddm --root /path/to/staging` writes under a staging root. To revert, restore the printed backups, remove files newly installed by the command, and regenerate the GRUB menu if applicable.

## Usage

Choose i3 at login. To migrate an existing installation, reapply the modules or rerun the desktop installer with the new dependencies. The i3 config starts both Polybar panels, Picom, feh and xss-lock. The configs live in `$XDG_CONFIG_HOME/i3` and `$XDG_CONFIG_HOME/polybar` (default `~/.config`).

- Alt+Return opens Kitty and Alt+D opens Rofi, using private configs under
  `$XDG_CONFIG_HOME/virtuaverse` rather than changing other sessions.
- The bottom panel’s browser button launches
  `$BROWSER` (a single executable, default `firefox`). Install your chosen browser separately.
- Alt+1 through Alt+0 select workspaces I through X. Add Shift to move the focused window.
- Alt+Shift+C reloads the config and Alt+Shift+R restarts i3. Alt+Shift+E asks to exit.

The login screen shows up to three accounts. Use Left and Right or click a neighbor to switch. Press Enter to show the password field, then Enter again to sign in. Escape returns to account selection.

With multiple desktops available, press Tab from the password field and Enter to open the desktop list. Up and Down only highlight desktops while the list is open. Press Enter to select it and return to the password field. Escape cancels the choice.

## Credits

Based on [Patato's dotfiles](https://github.com/Patato777/dotfiles). The original GRUB installer is by [Federico Slongo](https://github.com/FedericoSlongo) and Pewrie Bontal. The dotfiles use the [MIT license](LICENSE). The images belong to their creators. Background artwork by [Valenberg](https://valenberg.com/), also available through the [VirtuaVerse Discord](https://discord.gg/virtuaverse). Silkscreen uses the [SIL Open Font License](sddm/assets/OFL-Silkscreen.txt).
