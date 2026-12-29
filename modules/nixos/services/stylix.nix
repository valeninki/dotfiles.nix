{
  inputs,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    inputs.stylix.nixosModules.stylix
  ];

  stylix = {
    enable = true;
    image = lib.mkDefault ../../../assets/Wallpapers/1920x1080/prunus.png;
    fonts = {
      sansSerif = {
        package = pkgs.fira;
        name = "Fira Sans";
      };

      serif = {
        package = pkgs.noto-fonts;
        name = "Noto Serif";
      };

      monospace = {
        name = "FiraCode Nerd Font";
      };

      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };
    icons = {
      enable = true;
      package = lib.mkDefault pkgs.papirus-icon-theme;
      light = "Papirus-Light";
      dark = "Papirus-Dark";
    };
    cursor = {
      package = lib.mkDefault pkgs.catppuccin-cursors.mochaRed;
      name = lib.mkDefault "catppuccin-mocha-red-cursors";
      size = lib.mkDefault 24;
    };
    opacity = {
      terminal = 0.7;
    };
    polarity = "dark";

    targets = {
      chromium.enable = false;
      gnome.enable = false;
      # Its overlay rebuilds Inkscape and virt-manager instead of using the cache.
      gtksourceview.enable = false;
      qt.enable = false;
    };
  };
}
