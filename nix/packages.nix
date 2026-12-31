{ pkgs, sddmTheme ? ../sddm }:
{
  sddm-theme = pkgs.runCommand "virtuaverse-sddm" { } ''
    mkdir -p "$out/share/sddm/themes"
    cp -r ${sddmTheme} "$out/share/sddm/themes/virtuaverse"
  '';

  grub-theme = pkgs.runCommand "virtuaverse-grub" {
    nativeBuildInputs = [ pkgs.buildPackages.grub2 ];
  } ''
    mkdir -p "$out"
    cp ${../grub/themes/virtuaverse}/*.png "$out/"
    grub-mkfont -s 32 -o "$out/menu.pf2" ${../sddm/assets/Silkscreen-Regular.ttf}
    substitute ${../grub/themes/virtuaverse/theme.txt} "$out/theme.txt" \
      --replace-fail "Victor's Pixel Font Regular 32" "Silkscreen Regular 32" \
      --replace-fail "left = 39%" "left = 35%" \
      --replace-fail "width = 34%" "width = 38%" \
      --replace-fail "item_spacing = 0" "item_height = 54"
  '';
}
