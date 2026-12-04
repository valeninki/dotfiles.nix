_:

{
  home.sessionVariables.QT_QPA_PLATFORM = "wayland;xcb";

  gtk.enable = true;

  qt = {
    enable = true;
    platformTheme.name = "gtk3";
    style.name = "adwaita-dark";
  };

  stylix.targets.qt.enable = false;
}
