{
  description = "VirtuaVerse i3 desktop, SDDM greeter and GRUB theme";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }: {
    nixosModules.default = import ./nix/nixos.nix;
    homeManagerModules.default = import ./nix/home.nix;

    packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system:
      import ./nix/packages.nix { pkgs = nixpkgs.legacyPackages.${system}; }
    );
  };
}
