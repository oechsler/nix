# Hyprland System Configuration
#
# System packages and services for Hyprland. User-level configuration lives in
# home-manager/desktop/hyprland/.
#
# Provides Hyprland/UWSM, the Hyprland and GTK portals, authentication dialogs,
# and the shared keyring, filesystem, and removable-media services needed by
# the session.
#
# Active when:
#   features.desktop.enable = true
#   features.desktop.wm = "hyprland"

{
  config,
  pkgs,
  lib,
  ...
}:

{
  config = lib.mkIf (config.features.desktop.enable && config.features.desktop.wm == "hyprland") {
    environment.systemPackages = with pkgs; [
      dunst
      gnome-disk-utility
      hyprpolkitagent
    ];

    xdg.portal = {
      enable = true;
      # Hyprland portal handles screen/input; GTK portal handles Settings
      # (color-scheme for WebKitGTK/Tauri apps)
      config.hyprland = {
        default = [
          "hyprland"
          "gtk"
        ];
      };
    };

    programs.hyprland = {
      enable = true;
      withUWSM = true;
    };

    services = {
      gnome.gnome-keyring.enable = true;
      gvfs.enable = true;
      udisks2.enable = true;
    };
  };
}
