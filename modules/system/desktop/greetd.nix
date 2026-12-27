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
  waylandSessions =
    if isKde then
      "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
    else
      pkgs.runCommand "greetd-wayland-sessions" { } ''
        mkdir -p "$out"
        for session in ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions/*.desktop; do
          [ -e "$session" ] || continue
          if [ "$(basename "$session")" != "hyprland.desktop" ]; then
            ln -s "$session" "$out/"
          fi
        done
      '';
  sessionWrapper = pkgs.writeShellScript "greetd-session-wrapper" ''
    exec ${pkgs.systemd}/bin/systemd-cat --identifier=wayland-session "$@"
  '';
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
    environment.etc."tuigreet/config.toml".text = ''
      [layout.widgets.status_bar]
      show_reset = false
      show_command = false
      show_session = true
      show_power = true
      show_background = false
      show_session_status = false
      show_caps_lock = false

      [keybindings]
      sessions = 3
      power = 12
    '';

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
              "--remember-user-session"
              "--session-wrapper ${sessionWrapper}"
            ]
            ++ [
              "--sessions ${waylandSessions}"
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
