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
  refreshRates = lib.unique (map (monitor: monitor.refreshRate) config.displays.monitors);
  backgroundFps = if builtins.length refreshRates == 1 then builtins.head refreshRates else null;
  matrixFps = if backgroundFps == null then 30 else backgroundFps;
  matrixSpeed = lib.concatStringsSep "," (
    map (speed: toString (speed / matrixFps)) [
      0.6
      1.8
    ]
  );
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
          command = lib.concatStringsSep " " (
            [
              "${lib.getExe pkgs.tuigreet}"
              "--width 60"
              "--asterisks"
              "--asterisks-char '●'"
              "--remember"
              "--remember-session"
              "--background matrix"
            ]
            ++ lib.optional (backgroundFps != null) "--background-fps ${toString backgroundFps}"
            ++ [
              "--matrix-colors '${
                lib.concatStringsSep "," [
                  "#${color "green"}"
                  "#${color "teal"}"
                  "#${color "surface1"}"
                ]
              }'"
              "--matrix-length 5,12"
              "--matrix-speed ${matrixSpeed}"
              "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
              "--theme '${tuigreetTheme}'"
            ]
          );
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
