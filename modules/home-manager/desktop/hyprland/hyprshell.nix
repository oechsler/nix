# Hyprshell window switcher
#
# Rust/GTK4 switcher with real modifier-release behavior, MRU ordering, and
# workspace-aware window switching. Super+W remains the Rofi window list.

{
  config,
  lib,
  pkgs,
  fonts,
  theme,
  ...
}:

let
  palette = config.theme.catppuccinPalette;
  previewInset = theme.gaps.inner / 4.0;
  previewSizeInset = builtins.div theme.gaps.inner 2;
  stripHash = value: builtins.substring 1 6 value;
  hyprshell = pkgs.hyprshell.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.python3 ];
    postPatch = (old.postPatch or "") + ''
      # Modifier-release binds must not require the released modifier.
      ${pkgs.python3}/bin/python3 <<'PY'
      from pathlib import Path
      import re

      path = Path("crates/windows-lib/src/keybinds.rs")
      source = path.read_text()
      release_keys = [
          "switch.modifier.to_keysym_l().into(),",
          "switch.modifier.to_keysym_r().into(),",
          'Box::from("Shift_L"),',
          'Box::from("Shift_R"),',
      ]
      for key in release_keys:
          pattern = r'mods: vec!\[(?:switch.modifier.to_str\(\)|"SHIFT")\],\n\s+key: ' + re.escape(key)
          source, count = re.subn(
              pattern,
              "mods: vec![],\n            key: " + key,
              source,
              count=1,
          )
          if count != 1:
              raise RuntimeError(f"expected exactly one modifier-release bind for {key}, got {count}")
      path.write_text(source)
      PY
      substituteInPlace crates/windows-lib/src/shared/workspaces.rs \
        --replace-fail 'set_cursor_from_name: Some("pointer"),' "" \
        --replace-fail 'connect_clicked[sender, id = self.workspace_id.clone()] => move |_| sender.output_sender().emit(WorkspacesOutput::Clicked(id.clone())),' ""
      substituteInPlace crates/windows-lib/src/shared/workspace_clients.rs \
        --replace-fail 'set_ellipsize: pango::EllipsizeMode::End,' \
          'set_ellipsize: pango::EllipsizeMode::End,
                        set_width_chars: 1,
                        set_max_width_chars: 12,' \
        --replace-fail 'set_width_request: scale(self.data.width, self.scale),' \
          'set_width_request: (scale(self.data.width, self.scale) - ${toString previewSizeInset}).max(1),' \
        --replace-fail 'set_height_request: scale(self.data.height, self.scale),' \
          'set_height_request: (scale(self.data.height, self.scale) - ${toString previewSizeInset}).max(1),' \
        --replace-fail 'f64::from(scale(self.data.x, self.scale)),' \
          'f64::from(scale(self.data.x, self.scale)) + ${lib.strings.floatToString previewInset},' \
        --replace-fail 'f64::from(scale(self.data.y, self.scale)),' \
          'f64::from(scale(self.data.y, self.scale)) + ${lib.strings.floatToString previewInset},' \
        --replace-fail 'set_cursor_from_name: Some("pointer"),' "" \
        --replace-fail 'connect_clicked[sender, id = self.id] => move |_| sender.output_sender().emit(WorkspaceClientsOutput::Clicked(id)),' ""
    '';
  });
  hyprshellConfig = pkgs.writeText "hyprshell-config.json" (
    builtins.toJSON {
      version = 4;
      windows = {
        switch = {
          modifier = "super";
          key = "Tab";
          filter_by = [ ];
          switch_workspaces = true;
        };
      };
    }
  );
  hyprshellStyle = pkgs.writeText "hyprshell-style.css" ''
    @define-color base ${palette.base.hex};
    @define-color surface0 ${palette.surface0.hex};
    @define-color surface1 ${palette.surface1.hex};
    @define-color text ${palette.text.hex};

    :root {
      --bg-window-color: alpha(@base, ${lib.strings.floatToString theme.alpha.container});
      --workspace-color: transparent;
      --client-color: alpha(@text, ${lib.strings.floatToString theme.alpha.inactive});
      --bg-color-hover: alpha(@surface1, ${lib.strings.floatToString theme.alpha.hover});
      --text-color: @text;
      --border-color: @surface1;
      --border-color-active: #${stripHash palette.${config.catppuccin.accent}.hex};
      --border-radius: ${toString theme.radius.default}px;
      --border-size: ${toString theme.border.width}px;
      --window-padding: ${toString theme.gaps.outer}px;
    }

    * {
      font-family: "${fonts.ui.font}";
    }

    .window {
      background: transparent;
      background-color: transparent;
      padding: ${toString theme.gaps.inner}px;
    }

    .monitor {
      background: var(--bg-window-color);
      box-shadow: none;
      border: ${toString theme.border.width}px solid #${
        stripHash palette.${config.catppuccin.accent}.hex
      };
      border-radius: ${toString theme.radius.default}px;
      padding: ${toString theme.gaps.outer}px;
    }

    flowboxchild {
      padding: ${toString (theme.gaps.inner / 2)}px;
    }

    .client,
    .workspace {
      border: ${toString theme.border.width}px solid var(--border-color);
      border-radius: ${toString theme.radius.default}px;
      color: var(--text-color);
      padding: ${toString theme.gaps.inner}px;
      transition: 150ms ease;
    }

    .workspace {
      background: var(--workspace-color);
    }

    .client {
      background: var(--client-color);
      border: none;
      border-radius: ${toString theme.radius.small}px;
      min-width: 0;
      min-height: 0;
      padding: 0;
    }

    .client.active,
    .workspace.active {
      border-color: #${stripHash palette.${config.catppuccin.accent}.hex};
      color: var(--text-color);
    }

    .workspace.active {
      background: var(--workspace-color);
    }

    .client.active {
      background: var(--client-color);
    }

    .workspace:hover {
      background: var(--workspace-color);
    }

    .client:hover {
      background: var(--client-color);
    }

    .workspace.active:hover {
      background: var(--workspace-color);
    }

    .client.active:hover {
      background: var(--client-color);
    }

    .client-image {
      margin-top: ${toString (theme.gaps.inner / 2)}px;
      margin-bottom: ${toString (theme.gaps.inner / 2)}px;
    }
  '';
in

{
  home.packages = [ hyprshell ];

  xdg.configFile."hyprshell/config.json".source = hyprshellConfig;
  xdg.configFile."hyprshell/styles.css".source = hyprshellStyle;

  systemd.user.services.hyprshell = {
    Unit = {
      Description = "Hyprshell window switcher";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      X-Restart-Triggers = [
        hyprshell
        hyprshellConfig
        hyprshellStyle
      ];
    };
    Service = {
      ExecStart = "${hyprshell}/bin/hyprshell run";
      # GTK 4's background-effect protocol otherwise suppresses Hyprland's layer-rule blur.
      Environment = [
        "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
        "GDK_WAYLAND_DISABLE=ext_background_effect_manager_v1"
      ];
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
