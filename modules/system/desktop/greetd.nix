# Shared greetd login configuration for graphical desktop sessions.
#
# tuigreet lists installed Wayland sessions and uses the configured
# Catppuccin palette. Login and autologin both use greetd's PAM service.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  palette =
    (lib.importJSON "${config.catppuccin.sources.palette}/palette.json")
    .${config.theme.catppuccin.flavor}.colors;
  color = name: lib.removePrefix "#" palette.${name}.hex;
  accent = color config.theme.catppuccin.accent;
  tuigreetTheme = lib.concatStringsSep ";" [
    "border=#${color "surface1"}"
    "text=#${color "text"}"
    "prompt=#${accent}"
    "time=#${color "overlay1"}"
    "action=#${color "blue"}"
    "button=#${color "surface0"}"
    "container=#${color "base"}"
    "input=#${color "text"}"
    "danger=#${color "red"}"
  ];
  isKde = config.features.desktop.wm == "kde";
  sessionCommand =
    if isKde then
      "${pkgs.kdePackages.plasma-workspace}/bin/startplasma-wayland"
    else
      "${pkgs.uwsm}/bin/uwsm start hyprland-uwsm.desktop";
in
{
  config = lib.mkIf config.features.desktop.enable {
    services.greetd = {
      enable = true;
      settings = {
        default_session = {
          command = lib.concatStringsSep " " [
            "${lib.getExe pkgs.tuigreet}"
            "--time"
            "--asterisks"
            "--remember"
            "--remember-session"
            "--sessions /run/current-system/sw/share/wayland-sessions"
            "--theme '${tuigreetTheme}'"
          ];
          user = "greeter";
        };
      }
      // lib.optionalAttrs (config.features.desktop.login == "autologin") {
        initial_session = {
          command = sessionCommand;
          user = config.user.name;
        };
      };
    };

    security.pam.services.greetd = {
      enableGnomeKeyring = !isKde;
      kwallet.enable = isKde;
    };

    environment.systemPackages = [
      config.theme.cursor.package
    ];
  };
}
