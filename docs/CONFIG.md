# Configuration Guide

This is the user guide for configuring the NixOS setup. It explains the options
you normally change, their defaults, and common patterns for adapting a host.
Host-specific values belong in host modules.

## How to Use This Guide

Configuration is applied in three steps:

1. Choose the capabilities a host should provide in `features`.
2. Adjust shared values such as the user, theme, displays, or idle timeouts.
3. Add host-specific services and secrets in the host module.

Most defaults are enabled for a desktop host. Child features inherit the state
of their parent unless they are explicitly overridden. A minimal host override
can therefore be small:

```nix
features = {
  desktop.wm = "hyprland";
  dev.enable = true;
  gaming.enable = false;
};
```

After changing a host configuration, apply it with the repository's normal
flake command, for example `sudo nixos-rebuild switch --flake .#my-host`.

## Guide Map

- [Feature Toggles](#feature-toggles): select system capabilities and applications.
- [Shared Options](#shared-options): customize behavior after capabilities are selected.
- [System Requirements](#system-requirements): installation constraints and required storage layout.

The feature section follows the order in which a host is usually designed:
hardware and security, networking, desktop, virtualization, gaming, LLM,
development, operations, and applications. The shared options section then
covers session behavior, identity, appearance, locale, displays, input, and
autostart.

## Feature Toggles

Most desktop-oriented features default to enabled. LLM services are an explicit
exception and remain disabled until enabled. Child features usually inherit
their parent switch and can be overridden independently. Examples are shown in
the section for each feature.

### Hardware & Boot

These options describe the machine and the guarantees required before
userspace configuration starts. Hardware values are normally host-specific;
the remaining options control boot-time storage and persistence.

| Option                                   | Default     | Description                                                                                               |
| ---------------------------------------- | ----------- | --------------------------------------------------------------------------------------------------------- |
| `features.hardware.formFactor`           | `"desktop"` | Machine form factor: `"desktop"`, `"laptop"`, or `"headless"`.                                            |
| `features.hardware.cpu`                  | `null`      | CPU vendor: `"amd"` or `"intel"`; selects microcode.                                                      |
| `features.hardware.gpu`                  | `null`      | GPU vendor: `"amd"` or `"intel"`; selects graphics and VA-API support. NVIDIA is not supported.           |
| `features.hardware.unifiedMemory.enable` | `false`     | Enables a larger dynamic system-memory aperture for AMD APUs.                                             |
| `features.hardware.unifiedMemory.size`   | `null`      | Required explicit maximum GTT aperture in MiB when enabled.                                               |
| `features.kernel`                        | `"cachyos"` | Kernel variant, such as `"cachyos-v3"`, `"cachyos-v4"`, `"cachyos-lts"`, `"default"`, or `"default-lts"`. |
| `features.secureBoot.enable`             | `false`     | UEFI Secure Boot via lanzaboote.                                                                          |
| `features.impermanence.enable`           | `true`      | Impermanent root with btrfs rollback on boot.                                                             |
| `features.impermanence.extraPaths`       | `[]`        | Additional paths to persist.                                                                              |
| `features.snapshots.enable`              | `true`      | Automatic btrfs snapshots.                                                                                |

#### Form Factors

Choose the form factor that best describes how the machine is used. It changes
power handling and which user-facing features are enabled by default.

| Value      | Use it for                         | Behavior                                      |
| ---------- | ---------------------------------- | --------------------------------------------- |
| `desktop`  | A permanently attached workstation | Desktop session and desktop defaults enabled. |
| `laptop`   | A portable computer                | Battery- and lid-aware power handling.        |
| `headless` | A machine without a monitor        | No graphical session or GUI applications.     |

Example for a laptop:

```nix
features = {
  hardware = {
    formFactor = "laptop";
    cpu = "intel";
    gpu = "intel";
  };
};
```

For an AMD APU that needs more memory available to graphics workloads, enable
`unifiedMemory` and choose a size that fits the machine's RAM. This is an
optional hardware setting and is normally only needed for a specific workload.

The size must be selected explicitly for the host:

```nix
features.hardware.unifiedMemory = {
  enable = true;
  size = 32768; # MiB of system RAM available through the GTT aperture
};
```

Use `formFactor = "headless"` for a permanently running machine without a
monitor or graphical session:

```nix
features.hardware.formFactor = "headless";
```

This disables the desktop session, display manager, Plymouth, and GUI
applications by default. Console tools, services, networking, storage,
development tools, and server backends remain available. GUI frontends such as
virt-manager are omitted, while server features such as libvirt and Podman can
still be enabled. Headless hosts can still use services and hardware
acceleration when enabled.

Impermanence recreates the root filesystem on every boot. Persistent state is
kept under `/persist` and is declared by feature modules or
`features.impermanence.extraPaths`. Use `extraPaths` only for state that is not
already covered by a feature module. See
[INSTALL.md](INSTALL.md#impermanence) for the persistence paths and installation
layout.

```nix
features = {
  impermanence = {
    enable = true;
    extraPaths = [ "/var/lib/example" ];
  };
};
```

Snapshots are separate from impermanence. Impermanence controls what survives a
reboot; snapshots provide historical restore points for persistent Btrfs state.
Snapshots do not make undeclared root state persistent and are not a substitute
for backups. See [SNAPSHOTS.md](SNAPSHOTS.md) for restore, browse, and cleanup.

```nix
features = {
  snapshots = {
    enable = false;
  };
};
```

### Authentication & Security

Authentication, encryption, and boot integrity are configured independently
from the desktop session.

| Option                             | Default                     | Description                                                 |
| ---------------------------------- | --------------------------- | ----------------------------------------------------------- |
| `features.encryption.enable`       | `true`                      | LUKS full disk encryption.                                  |
| `features.encryption.unlockMethod` | `"tpm2"`                    | LUKS unlock method: `"tpm2"`, `"yubikey"`, or `"password"`. |
| `features.auth.totp.enable`        | `true`                      | TOTP for sudo and SSH.                                      |
| `features.auth.yubikey.enable`     | `unlockMethod == "yubikey"` | YubiKey authentication.                                     |
| `features.auth.ldap.enable`        | `false`                     | LLDAP authentication.                                       |
| `features.auth.ldap.uri`           | `null`                      | LDAP URI; required when LDAP is enabled.                    |
| `features.auth.ldap.baseDn`        | `null`                      | LDAP base DN; required when LDAP is enabled.                |

```nix
features = {
  encryption = {
    enable = true;
    unlockMethod = "yubikey";
  };
  auth = {
    totp = {
      enable = true;
    };
    yubikey = {
      enable = true;
    };
  };
};
```

#### SSH

SSH server access can use a synchronized URL/local key file and, optionally,
keys currently loaded in the SSH agent.

| Option                          | Default | Description                                    |
| ------------------------------- | ------- | ---------------------------------------------- |
| `features.ssh.enable`           | `false` | Enable the OpenSSH server.                     |
| `features.ssh.localKeys.enable` | `true`  | Accept keys from `user.keys`.                  |
| `features.ssh.agentKeys.enable` | `true`  | Accept keys currently loaded in the SSH agent. |

```nix
features = {
  ssh = {
    enable = true;
    localKeys = {
      enable = true;
    };
    agentKeys = {
      enable = true;
    };
  };
};
```

The SSH server uses the `user.keys` option described in [User Options](#user-options)
when `features.ssh.localKeys.enable` is enabled. Agent keys are controlled
independently with `features.ssh.agentKeys.enable`.

### Networking

Networking options describe connectivity rather than individual applications.
WiFi and SMB credentials are kept in SOPS; the host configuration only names
the networks and shares.

| Option                                  | Default | Description                                                  |
| --------------------------------------- | ------- | ------------------------------------------------------------ |
| `features.wifi.enable`                  | `true`  | WiFi profiles via SOPS secrets.                              |
| `features.wifi.disconnectOnEthernet`    | `false` | Disconnect WiFi while a wired Ethernet connection is active. |
| `features.wifi.networks`                | `[]`    | WPA2-PSK networks: `{ name, ssid }`.                         |
| `features.wifi.enterpriseNetworks`      | `[]`    | WPA2 Enterprise networks: `{ name, ssid, identity }`.        |
| `features.ipv6PrivacyExtensions.enable` | `true`  | IPv6 privacy extensions for NetworkManager.                  |
| `features.tailscale.enable`             | `true`  | Tailscale VPN; Trayscale tray app on desktop systems.        |
| `features.smb.enable`                   | `true`  | Automatic SMB network share mounts.                          |
| `features.smb.shares`                   | `[]`    | Shares to mount: `{ name, label, path, username? }`.         |

PSK networks require `name` and `ssid`; enterprise networks additionally
require `identity`. SMB shares are mounted below `~/smb/<label>/`, and their
`username` defaults to `user.name`.

On Hyprland and headless hosts, enabled WiFi, Bluetooth, and audio also install
the corresponding CLI management tools: `impala`, `bluetui`, and `wiremix`.
KDE uses its native network, Bluetooth, and audio tools instead.

```nix
features = {
  wifi = {
    enable = true;
    networks = [
      {
        name = "home";
        ssid = "Example WiFi";
      }
    ];
  };
  smb = {
    shares = [
      {
        name = "documents";
        label = "Documents";
        path = "//nas.example.org/Documents";
      }
    ];
  };
};
```

The defaults are suitable for most hosts. Usually only the WiFi networks and
shares need to be added here; credentials stay in SOPS rather than in the host
configuration.

### Desktop

This layer selects the interactive session and shared desktop integrations.
Desktop-specific settings are grouped below by the component they configure.

| Option                      | Default      | Description                                   |
| --------------------------- | ------------ | --------------------------------------------- |
| `features.desktop.enable`   | `true`       | Desktop environment and login manager.        |
| `features.desktop.wm`       | `"hyprland"` | Desktop: `"hyprland"` or `"kde"`.             |
| `features.desktop.login`    | `"greeter"`  | `"greeter"` or `"autologin"`.                 |
| `features.audio.enable`     | `true`       | PipeWire audio with PulseAudio compatibility. |
| `features.bluetooth.enable` | `true`       | Bluetooth support.                            |

```nix
features = {
  desktop = {
    wm = "kde";
    login = "greeter";
  };
};
```

#### Browser

The selected browser uses a managed profile with the configured dashboard,
search engine, cookie allowlist, Catppuccin theme and website styles, and Dark
Reader. Five color-coded containers are available: Blue, Orange, Green, Pink,
and Purple. New tabs open without a container prompt. The built-in password
manager is disabled; use Proton Pass to save and autofill passwords. Stylus
applies managed Catppuccin styles. Dark Reader is excluded on those sites and
can be given additional exclusions; it is disabled for the Latte flavor.

| Option                                          | Default                       | Description                                                        |
| ----------------------------------------------- | ----------------------------- | ------------------------------------------------------------------ |
| `features.desktop.browser.enable`               | `true`                        | Enable the managed default browser.                                |
| `features.desktop.browser.type`                 | `"librewolf"`                 | Select `"librewolf"` or `"firefox"`.                               |
| `features.desktop.browser.newTabPage`           | `https://dash.at.oechsler.it` | URL opened by the managed new-tab extension.                       |
| `features.desktop.browser.searchEngine`         | `"ddg"`                       | Default browser search engine identifier.                          |
| `features.desktop.browser.cookieAllowlist`      | `[]`                          | Additional sites allowed to keep first-party cookies and sessions. |
| `features.desktop.browser.darkReaderExclusions` | `[]`                          | Additional Dark Reader site patterns to exclude.                   |

```nix
features = {
  desktop = {
    browser = {
      enable = true;
      type = "librewolf";
      newTabPage = "https://dash.example.com";
      searchEngine = "ddg";
      cookieAllowlist = [ "https://example.org" ];
      darkReaderExclusions = [ "example.org" ];
    };
  };
};
```

#### Pinned Dock/Taskbar Apps

Pinned applications control desktop presentation, not package installation.
The default list follows the enabled feature groups and the selected file
manager.

| Option                                    | Default           | Description                                         |
| ----------------------------------------- | ----------------- | --------------------------------------------------- |
| `features.desktop.pinnedApps.declarative` | `true`            | Enforce the pinned app list on every desktop start. |
| `features.desktop.pinnedApps.entries`     | Feature-dependent | Desktop files pinned to the dock or taskbar.        |

```nix
features = {
  desktop = {
    pinnedApps = {
      declarative = true;
      entries = [
        "firefox"
        "kitty"
      ];
    };
  };
};
```

The effective default starts with the selected browser, `yazi` or the GUI file
manager (`org.kde.dolphin` on KDE, `org.gnome.Nautilus` otherwise), and `kitty`.
It is extended by feature toggles:

- `features.dev.enable` adds Neovim
- `features.apps.enable` adds Obsidian, Vesktop, and Spotify; with
  `features.flatpak.enable`, it also adds Fluxer immediately after Vesktop
- `features.gaming.enable` adds Steam

Each entry is a desktop file name without the `.desktop` suffix, such as
`"firefox"`.

#### KDE Desktop Options

| Option                                       | Default | Description                                              |
| -------------------------------------------- | ------- | -------------------------------------------------------- |
| `features.desktop.kde.favorites.declarative` | `true`  | Enforce KDE Kickoff favorites on every KDE start.        |
| `features.desktop.kde.favorites.entries`     | `null`  | KDE Kickoff favorites; KDE supplies defaults when unset. |
| `features.desktop.kde.tray.shown`            | `null`  | KDE tray items displayed directly in the panel.          |
| `features.desktop.kde.tray.hidden`           | `null`  | KDE tray items kept behind the tray popup.               |

```nix
features = {
  desktop = {
    kde = {
      favorites = {
        declarative = true;
        entries = [ "librewolf" "org.kde.dolphin" "kitty" "systemsettings" ];
      };
      tray = {
        shown = [ "org.kde.plasma.networkmanagement" "org.kde.plasma.volume" ];
      };
    };
  };
};
```

#### File Manager

`features.desktop.fileManager` selects the primary file manager and keeps the
desktop shortcuts, MIME associations, and pinned applications consistent.

| Option                                | Default     | Description                                                                          |
| ------------------------------------- | ----------- | ------------------------------------------------------------------------------------ |
| `features.desktop.fileManager`        | `"default"` | Select the GUI or terminal-based file manager.                                       |
| `features.desktop.trashRetentionDays` | `14`        | Automatically remove trash items older than this many days; `null` disables cleanup. |

| Value        | Behavior                                                           |
| ------------ | ------------------------------------------------------------------ |
| `"default"`  | Use Nautilus on Hyprland or Dolphin on KDE.                        |
| `"terminal"` | Use Yazi from Kitty and remove the GUI file manager from the pins. |

```nix
features = {
  desktop = {
    fileManager = "terminal";
  };
};
```

Yazi integrations follow the existing feature toggles. Heavy preview
integrations are enabled only when their corresponding application or
development feature is enabled.

The user-level `trash-empty` timer runs daily and removes items older than
`features.desktop.trashRetentionDays`. It runs when the user's systemd
manager is active; a persistent timer catches up after the next login if the
scheduled run was missed. The Fish `rm` alias and file managers using the
freedesktop trash both use the user's trash.

Press `Space` followed by `.` in Yazi to toggle hidden files. The shortcut is
configured in the Yazi module and is available independently of the preview
feature toggles.

#### File Manager Bookmarks

Bookmarks are shared across the supported file managers. The same declarative
list is rendered as GTK bookmarks, KDE places, or Yazi shortcuts depending on
the active desktop.

| Option                           | Default           | Description                           |
| -------------------------------- | ----------------- | ------------------------------------- |
| `features.fileManager.bookmarks` | Feature-dependent | Sidebar bookmarks and Yazi shortcuts. |

By default, bookmarks are generated from the XDG user directories and add the
Nextcloud directory when `features.apps.enable` is enabled. Setting
`features.fileManager.bookmarks` replaces this generated list.

```nix
features = {
  fileManager = {
    bookmarks = [
      {
        name = "Projects";
        path = "/home/user/Projects";
        icon = "folder-development";
      }
    ];
  };
};
```

Each entry has a display `name`, an absolute `path`, and an optional icon. The
`icon` field defaults to `"folder"`. Bookmarks are managed declaratively for
Nautilus, Dolphin, and Yazi.

#### Waybar Tray Icons

Waybar's system tray uses Papirus icons for common applications. This option
applies to Hyprland; KDE manages tray icons through Plasma.

| Option                        | Default | Description                                                     |
| ----------------------------- | ------- | --------------------------------------------------------------- |
| `features.desktop.tray.icons` | `{}`    | Custom StatusNotifierItem ID to icon name or icon path mappings |

Default mappings are feature-gated and automatically applied. Custom mappings
override entries with the same StatusNotifierItem ID.

| Feature Flag                                       | App         | StatusNotifierItem ID       | Icon mapping                      |
| -------------------------------------------------- | ----------- | --------------------------- | --------------------------------- |
| `features.gaming.enable`                           | Steam       | `steam`                     | `steam_tray_mono`                 |
| `features.apps.enable`                             | Nextcloud   | `Nextcloud`                 | `state-ok`                        |
| `features.apps.enable`                             | Proton Pass | `Proton Pass_status_icon_1` | `dialog-password-panel`           |
| `features.apps.enable`                             | Vesktop     | `vesktop_status_icon_1`     | `discord-tray`                    |
| `features.apps.enable` + `features.flatpak.enable` | Fluxer      | `Fluxer_status_icon_1`      | Scaled Fluxer tray logo (`24x24`) |
| `features.tailscale.enable`                        | Trayscale   | `dev.deedles.Trayscale`     | `network-vpn`                     |

```nix
features = {
  desktop = {
    tray = {
      icons = {
        "MyApp" = "my-app-icon";
        steam = "custom_steam_icon";
      };
    };
  };
};
```

### Virtualisation

Virtualisation is split into a master switch and two independent child
features. The master switch disables the resulting container and VM
configuration; child options can still be selected independently.

| Option                                     | Default | Description                                 |
| ------------------------------------------ | ------- | ------------------------------------------- |
| `features.virtualisation.enable`           | `true`  | Master switch for container and VM support. |
| `features.virtualisation.container.enable` | `true`  | Podman with Docker-compatible CLI.          |
| `features.virtualisation.vm.enable`        | `true`  | QEMU/KVM, libvirt, and virt-manager.        |

```nix
features = {
  virtualisation = {
    enable = true;
    container = {
      enable = true;
    };
    vm = {
      enable = false;
    };
  };
};
```

### Gaming

Gaming enables the shared Steam/Proton toolchain. The Steam Machine option is
separate because it adds a login session rather than changing the desktop
session itself.

| Option                                | Default | Description                                          |
| ------------------------------------- | ------- | ---------------------------------------------------- |
| `features.gaming.enable`              | `true`  | Steam, Proton-GE, Gamescope, GameMode, and MangoHud. |
| `features.gaming.steamMachine.enable` | `false` | Steam Gamescope session in SDDM.                     |

```nix
features = {
  gaming = {
    enable = true;
    steamMachine = {
      enable = false;
    };
  };
};
```

### LLM

The LLM feature is disabled by default. Enable it when the host should provide a
local AI service:

```nix
features.llm.enable = true;
```

| Backend   | Choose it when                        |
| --------- | ------------------------------------- |
| Ollama    | You want the simplest local setup.    |
| llama.cpp | You need explicit local file control. |
| Both      | You intentionally need both services. |

Both backends use the same GPU and system memory. Running both is usually not
useful on a small or unified-memory system.

Models can declare optional `inputModalities` and `outputModalities` lists using
`text`, `image`, `audio`, `video`, or `pdf`. This metadata is passed to OpenCode
so it knows what a model can accept or produce; it does not add support that the
model or backend lacks.

#### Ollama

Ollama manages its local service data for you. Use the options below when you
need to change its availability, network access, or conversation length.

| Option                            | Default | Description                             |
| --------------------------------- | ------- | --------------------------------------- |
| `features.llm.ollama.enable`      | `true`  | Start Ollama.                           |
| `features.llm.ollama.server`      | `false` | Allow access from other machines.       |
| `features.llm.ollama.context`     | `32768` | Default conversation context in tokens. |
| `features.llm.ollama.unloadAfter` | `"5m"`  | Unload inactive models after this time. |

```nix
features.llm = {
  enable = true;
  ollama = {
    context = 32768;
    unloadAfter = "5m";
  };
};
```

Declare each Ollama model's supported media so OpenCode can route image or other
media inputs correctly:

```nix
features.llm.ollama.models."gemma3:12b" = {
  name = "Gemma 3 12B";
  inputModalities = [ "text" "image" ];
};
```

The model must support the declared modality; metadata does not add capabilities
to a text-only model.

Set `server = true` only when another machine needs access. Ollama then listens
on port `11434` without authentication. Use a trusted network or an authenticated
HTTPS gateway.

#### llama.cpp

Use llama.cpp when the host should manage its local inference files
declaratively. Files are fetched during the system build instead of being
downloaded by the running service.

| Option                          | Default                              | Description                             |
| ------------------------------- | ------------------------------------ | --------------------------------------- |
| `features.llm.llamaCpp.enable`  | `false`                              | Start llama.cpp.                        |
| `features.llm.llamaCpp.backend` | `"vulkan"` on AMD, otherwise `"cpu"` | Select the compute backend.             |
| `features.llm.llamaCpp.server`  | `false`                              | Allow access from other machines.       |
| `features.llm.llamaCpp.port`    | `8080`                               | API port.                               |
| `features.llm.llamaCpp.context` | `32768`                              | Default conversation context in tokens. |
| `features.llm.llamaCpp.output`  | `16384`                              | Maximum response length in tokens.      |

Keep `server = false` unless another machine needs access. When remote access is
enabled, the service has no built-in authentication and should only be exposed
to a trusted network.

For multimodal GGUFs, set `inputModalities` on the model. If the model needs a
separate projector, add a hash-pinned `source.mmproj` with its Hugging Face
`repo`, `file`, `revision`, and `sha256`; the generated llama.cpp preset loads
it with that model. Declare only modalities supported by both the model and the
backend. Metadata informs OpenCode's model capabilities; it does not enable
backend features that are unavailable for that model or input format. Large
projectors and long contexts also consume additional system or GPU memory.

For a host that intentionally uses both backends, enable both child options:

```nix
features.llm = {
  enable = true;
  ollama.enable = true;
  llamaCpp.enable = true;
};
```

This is useful for comparison or migration, but both backends consume resources
independently and may compete for the same memory and accelerator.

#### OpenCode

OpenCode is the client component in the LLM feature group. It can run without
development toolchains or a locally hosted inference backend; it includes model
providers, MCP integrations, agents, and optional formatters. Its default model
is `openai/gpt-6-luna`. The standard OpenAI provider also exposes
`gpt-6.1-terra` and `gpt-6.1-sol`. The generated server configuration uses
OpenCode's native V2 schema; the terminal theme and enabled interface animations
are configured separately in `cli.json`.

| Option                                | Default               | Purpose                                               |
| ------------------------------------- | --------------------- | ----------------------------------------------------- |
| `features.llm.opencode.enable`        | `features.dev.enable` | Install and configure OpenCode independently.         |
| `features.llm.opencode.defaultModel`  | `openai/gpt-6-luna`   | Model selected by default.                            |
| `features.llm.opencode.provider`      | Built-in providers    | Additional or overridden providers.                   |
| `features.llm.opencode.mcp`           | `{}`                  | MCP servers for OpenCode.                             |
| `features.llm.opencode.formatter`     | `{}`                  | Additional formatters and overrides.                  |
| `features.llm.opencode.settings`      | `{}`                  | Additional OpenCode settings.                         |
| `features.llm.opencode.server.enable` | `false`               | Keep the shared server running as a user service.     |
| `features.llm.opencode.server.remote` | `false`               | Enable OpenTunnel remote access; requires the server. |

On a headless host, OpenCode can be enabled without activating development
toolchains:

```nix
features = {
  dev.enable = false;
  llm.opencode = {
    enable = true;
    defaultModel = "llama-cpp/example-model";
    server = {
      enable = true;
      remote = true;
    };
  };
};
```

`features.llm.enable` controls local inference backends; OpenCode itself can be
enabled independently with `features.llm.opencode.enable`. When
`features.dev.enable` is false, OpenCode does not add the language-based default
formatter set. Custom formatters can still be configured explicitly under
`features.llm.opencode.formatter`.

The shared server is the same V2 service used by the CLI and web/mobile clients;
this does not create a separate `opencode serve` instance. When enabled, a
systemd user unit starts OpenCode's managed shared background service and
synchronizes the OpenTunnel setting before startup; it does not supervise a
second server process. Remote access exposes the service over the internet, so
enable it only on a trusted host and retain the server password.
Enabling the server also enables systemd user lingering, so it starts at boot
and remains available after logout. The host still needs to be powered on and
connected to the network.

Generate a short-lived pairing link whenever needed:

```sh
opencode pair --remote
```

Links expire after five minutes; authenticated browser/app sessions last up to
30 days. Changing the OpenCode service password signs out all existing
sessions. The server options do not manage that password or automatically
revoke pairings.

Each enabled local backend contributes a provider. Select an entry with
`provider/name`:

```nix
features.llm.opencode.defaultModel = "ollama/example-model:latest";
```

The generated OpenCode V2 model filter disables discovered models not declared
in Nix for configured providers. This compensates for OpenCode V2 currently
ignoring the legacy provider `whitelist` and `blacklist` fields. It filters the
model catalog; it is not a security boundary against a project or other config
that explicitly enables additional models. Provider-supported variants remain
settings on the same model, not separate models or server instances; selecting
one does not reload llama.cpp or change the provider.

Remote providers are configured separately. They need their own endpoint, model
list, and credentials, and do not add models to local backends:

```nix
features.llm.opencode.provider."ollama-remote" = {
  name = "Ollama (Remote)";
  package = "@ai-sdk/openai-compatible";
  baseURL = "https://ollama.example.com/v1";
  apiKeySecret = "opencode/provider/ollama-remote/api-key";
  models."example-model" = {
    name = "Example Model";
    context = 32768;
    output = 16384;
  };
};
```

Set `context` and `output` when the remote endpoint has limits. Use
`apiKeySecret` for credentials.

When development tooling is enabled, formatter entries are generated for the
languages selected by `features.dev.languages`; custom formatters and overrides
belong under `features.llm.opencode.formatter`. Use project lint, type-check, or
compiler commands through the agent workflow for diagnostics and validation.

Local and remote providers can be used together. Enable the relevant backend on
the host that provides it.
Both APIs have no authentication, so use a trusted network or an authenticated
HTTPS gateway.

The standard `openai` provider is included with its declared model list by
default. Disable it for a host with
`features.llm.opencode.provider.openai.enable = false;`. Disabled providers are
omitted from the generated configuration and denied by the provider policy; the
model filter also disables any discovered OpenAI models. The policy allows only
configured providers and denies others by default.

MCP servers are configured separately under `features.llm.opencode.mcp`. Remote
servers can use a SOPS-managed token:

```nix
features.llm.opencode.mcp.example-server = {
  enable = true;
  url = "https://mcp.example.com/api";
  tokenSecret = "opencode/mcp/example-server/token";
};
```

### Development

The Development feature provides the command-line tools, language servers,
formatters, editors, and optional IDE integrations used for software work.

#### Language Toolchains

The default setup includes toolchains, language servers, diagnostics, and
formatters for:

- C/C++: Clang, LLD, `clangd`, `clang-format`
- CMake: `cmake-language-server`, `cmake-format`
- CSS/SCSS: CSS-Language-Server, `prettierd`
- Docker: Dockerfile-Language-Server, Hadolint
- Fish: `fish-lsp`, `fish_indent`
- Go: Go, `gopls`, `gofumpt`, `golangci-lint`
- HTML: HTML-Language-Server, `prettierd`
- Java: JDK, Gradle, `jdt-language-server`, `google-java-format`
- JavaScript/TypeScript: Bun, `typescript-language-server`, `prettierd`
- JSON: `vscode-json-languageserver`, `prettierd`
- Kotlin: Kotlin, Gradle, `kotlin-language-server`, `ktlint`, Detekt
- Lua: `lua-language-server`, `stylua`
- Markdown: `marksman`, `prettierd`
- Nix: `nixd`, `nil`, `nixfmt`
- Python: `pyright`, `ruff`
- Rust: `rustc`, Cargo, Clippy, `rust-analyzer`, `rustfmt`
- Shell: `bash-language-server`, `shfmt`, ShellCheck
- SQL: `sqls`, `sql-formatter`
- Terraform/OpenTofu: `terraform-ls`, `tofu fmt`, `tflint`
- TOML: `taplo`
- YAML: `yaml-language-server`, `prettierd`, `yamllint`

#### Editors and IDEs

Neovim is the default terminal editor with completion, diagnostics, LSP
navigation, syntax highlighting, and format-on-save. JetBrains IDEs and DBeaver
are optional GUI tools; GoLand and RustRover are selected by default.
The Neovim file explorer follows Vim navigation: `j`/`k` move down/up, `l`
enters a selected directory, and `h` returns to its parent. `Enter` opens a
file or expands a directory; `Backspace` closes a directory. Changing directory
also updates Neovim's working directory.

| Option                           | Default                    | Description                                             |
| -------------------------------- | -------------------------- | ------------------------------------------------------- |
| `features.dev.enable`            | `true`                     | Development languages, tools, and IDEs.                 |
| `features.dev.languages`         | `[]`                       | Languages to enable; an empty list means all languages. |
| `features.dev.jetbrains.enable`  | `dev.enable`               | JetBrains IDEs as a group.                              |
| `features.dev.jetbrains.entries` | `[ "goland" "rustrover" ]` | JetBrains IDEs to install.                              |
| `features.dev.android.enable`    | `false`                    | Android SDK and Android build tools.                    |
| `features.dev.dbeaver.enable`    | `dev.enable`               | DBeaver database GUI.                                   |

All development languages are enabled by default. Disable individual language
toolchains when a host does not need them; this affects the system packages and
Neovim. OpenCode's built-in formatter selection follows these languages only
when the development feature is enabled:

```nix
features.dev.languages = [
  "nix"
  "rust"
  "lua"
];
```

Available language names are `c`, `cmake`, `css`, `docker`, `go`, `html`, `java`,
`javascript`, `json`, `kotlin`, `lua`, `markdown`, `nix`, `python`, `rust`,
`scss`, `shell`, `sql`, `terraform`, `toml`, `typescript`, and `yaml`. The list
is an allowlist: languages not listed are not installed or configured in Neovim
or selected for OpenCode's automatic formatters.

#### Neovim Keybindings

The leader key is `Space`. The file explorer uses `j`/`k` to move, `l` to open
or expand, and `h` to go to the parent or close an expanded directory.

| Keys                          | Action                                                      |
| ----------------------------- | ----------------------------------------------------------- |
| `Esc`                         | Clear search highlights.                                    |
| `Esc`, `Esc` in terminal      | Exit terminal mode.                                         |
| `<leader>ff` / `<leader>fg`   | Find files / search text across files.                      |
| `<leader>fb` / `<leader>fh`   | List buffers / search help.                                 |
| `<leader>fd` / `<leader>fr`   | Show diagnostics / resume Telescope search.                 |
| `<leader>f.` / `<leader>ft`   | Recent files / TODO comments.                               |
| `<leader>/`                   | Search in the current buffer.                               |
| `<leader>fs`                  | Search and replace (also works on a visual selection).      |
| `<leader>gb` / `<leader>gp`   | Toggle Git blame / preview the current hunk.                |
| `<leader>gr` / `<leader>gs`   | Reset / stage the current Git hunk.                         |
| `<leader>e`                   | Focus the file explorer.                                    |
| `Enter` / `Backspace`         | Open/expand the selected node / close a directory.          |
| `s` / `S`                     | Flash jump / Flash Treesitter jump.                         |
| `<leader>h/j/k/l`             | Focus the left/down/up/right split.                         |
| `<leader>Enter` / `<leader>-` | Create a vertical / horizontal split.                       |
| `<leader>q` / `<leader>z`     | Close the current split / keep only the current split.      |
| `Ctrl+h/j/k/l`                | Resize the current split.                                   |
| `<leader>1`–`<leader>9`       | Switch to buffer 1–9.                                       |
| `<leader>t` / `<leader>w`     | Create / close a buffer.                                    |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Switch to the next / previous buffer.                       |
| `Alt+Left` / `Alt+Right`      | Move the current buffer left / right.                       |
| `<leader>bp` / `<leader>bc`   | Pick a buffer / pick a buffer to close.                     |
| `<leader>cf`                  | Format the current buffer.                                  |
| `<leader>mp`                  | Toggle Markdown preview (Markdown buffers only).            |
| `<leader>ot`                  | Toggle the OpenCode panel.                                  |
| `<leader>oa` / `<leader>os`   | Ask OpenCode about `@this` / select OpenCode.               |
| `<leader>of/or/oi`            | Ask OpenCode to fix diagnostics / review / implement.       |
| `<leader>op`                  | Select an OpenCode prompt.                                  |
| `<leader>on` / `<leader>ou`   | Start a new OpenCode session / undo its last change.        |
| `go` / `goo`                  | Send the selected object / current line to OpenCode.        |
| `Ctrl+Shift+U/D`              | Scroll the OpenCode session up / down.                      |
| `gd/gD/gr/gi`                 | LSP definition / declaration / references / implementation. |
| `K`                           | Show LSP hover documentation.                               |
| `<leader>ca` / `<leader>rn`   | LSP code action / rename.                                   |
| `<leader>ds`                  | Show LSP document symbols.                                  |

#### JetBrains IDEs

Available JetBrains values include `clion`, `datagrip`, `goland`, `idea-oss`,
`idea-ultimate`, `phpstorm`, `pycharm`, `rider`, `rustrover`, and `webstorm`.
`android-studio` additionally requires `features.dev.android.enable = true`.

#### Android Development

Android tooling is disabled by default. Enable it to configure Android Studio
and its emulator environment:

```nix
features.dev.android.enable = true;
```

Add `android-studio` to `features.dev.jetbrains.entries` when the IDE is also
needed.

```nix
features = {
  dev.jetbrains.entries = [ "goland" "rustrover" ];
};
```

### Git

Git is configured for a CLI-first workflow. No additional Git setup is normally
needed after applying the system configuration.

#### Defaults

| Behavior              | Default                                       |
| --------------------- | --------------------------------------------- |
| Editor                | Neovim                                        |
| Diff viewer           | Delta with the active Catppuccin theme        |
| Diff layout           | Side-by-side with navigation and line numbers |
| Conflict markers      | `zdiff3`                                      |
| Pull behavior         | Rebase with auto-stash                        |
| Conflict reuse        | Enabled through `rerere`                      |
| Remote branch cleanup | Enabled during fetch                          |
| First push            | Automatically configures the upstream         |

The diff output uses Git's `histogram` algorithm for readable changes. Merge
conflicts use `zdiff3`, which includes the common base and makes both sides of a
conflict easier to compare. Previously resolved conflicts can be reused by Git
through `rerere`.

#### Staging Workflow

Use patch staging when a working tree contains several logical changes:

```bash
git patch       # select individual hunks
git staged      # review exactly what will be committed
git commit
```

Use `git unstage <file>` to remove one file from the index or
`git unstage-all` to clear the complete staging area without deleting worktree
changes.

#### Aliases

| Alias                | Command                        | Purpose                        |
| -------------------- | ------------------------------ | ------------------------------ |
| `git st`             | `status --short --branch`      | Compact status                 |
| `git d`              | `diff`                         | Unstaged changes               |
| `git staged`         | `diff --cached`                | Staged changes                 |
| `git patch`          | `add --patch`                  | Selective staging              |
| `git unstage`        | `restore --staged`             | Unstage selected files         |
| `git unstage-all`    | `restore --staged :/`          | Clear the complete index       |
| `git last`           | `log -1 HEAD`                  | Show the last commit           |
| `git lg`             | `log --graph --decorate --all` | Browse branch history          |
| `git amend`          | `commit --amend --no-edit`     | Amend without changing message |
| `git fixup <commit>` | `commit --fixup <commit>`      | Create a rebase fixup commit   |

### Operations

Operations features provide declarative access to infrastructure. Profiles,
clusters, and credentials are separate so the same module can be reused across
hosts.

| Option                                   | Default      | Description                                                                     |
| ---------------------------------------- | ------------ | ------------------------------------------------------------------------------- |
| `features.ops.enable`                    | `true`       | Infrastructure and operations tools.                                            |
| `features.ops.kubernetes.enable`         | `ops.enable` | Kubernetes tools with OIDC support.                                             |
| `features.ops.kubernetes.clusters`       | `[]`         | Kubernetes cluster definitions.                                                 |
| `features.ops.kubernetes.clusters.*`     | See module   | Cluster fields: `name`, `server`, `caData`, namespace, user, and OIDC settings. |
| `features.ops.kubernetes.defaultContext` | `""`         | Default Kubernetes context.                                                     |

```nix
features = {
  ops = {
    enable = true;
    kubernetes = {
      enable = true;
      clusters = [
        {
          name = "home";
          server = "https://k3s.example.org:6443";
          caData = "<base64-ca-data>";
          oidc = {
            issuerUrl = "https://auth.example.org/realms/main";
            clientId = "kubernetes";
          };
        }
      ];
      defaultContext = "";
    };
  };
};
```

### Applications

Applications are the highest-level user-facing features. The general switch
controls the desktop application set; application-specific options are grouped
under their respective feature.

| Option                           | Default       | Description                                   |
| -------------------------------- | ------------- | --------------------------------------------- |
| `features.apps.enable`           | `true`        | General desktop applications.                 |
| `features.apps.nextcloud.enable` | `apps.enable` | Nextcloud desktop client and synchronization. |

Fluxer is installed from its official Flatpak when both `features.apps.enable`
and `features.flatpak.enable` are enabled. It appears as a separate desktop app
alongside Vesktop, which remains the Discord client, and is pinned immediately
after Vesktop in the dock/taskbar.

PhotoCraft is installed from FlatPark when both `features.apps.enable` and
`features.flatpak.enable` are enabled. FlatPark is an independent community
package that tracks upstream PhotoCraft releases, so weekly Flatpak updates
apply without changing a Nix hash. PhotoCraft is the default app for PhotoCraft,
Paint.NET, OpenRaster, Krita, and Photoshop PSD/PSB files; common image formats
remain assigned to the image viewer.

LibreOffice Writer, Impress, and Calc are the office applications and handle
their respective Word/RTF/ODT, PowerPoint, and Excel/ODS/CSV formats by default.

Spotify is packaged with Spicetify and Catppuccin; Proton Pass also uses its
official Linux package. Since Nixpkgs can lag behind vendor releases, scheduled
CI checks both sources daily, updates their pinned versions and hashes, builds
the applications, and opens a pull request. These updates are not applied to
hosts until the reviewed change is merged and deployed. The general flake-input
update also runs daily; the CachyOS kernel update remains on its separate,
slower schedule.

When Fluxer and Flatpak are enabled, Home Manager places the Catppuccin Fluxer
CSS matching the configured flavor and accent in Fluxer's theme directory. In
Fluxer, add that directory under **User Settings → Themes** and enable the
imported theme once. Fluxer watches the directory, so later Nix updates refresh
the CSS without replacing Fluxer's settings or theme library.

```nix
features = {
  apps = {
    enable = true;
    nextcloud = {
      enable = true;
    };
  };
  flatpak.enable = true;
  appimage.enable = true;
};
```

### Flatpak

Use Flatpak for applications that are unavailable or impractical as Nix
packages. Prefer a native Nix package when one provides what you need.

| Option                    | Default | Description                 |
| ------------------------- | ------- | --------------------------- |
| `features.flatpak.enable` | `true`  | Enable Flatpak and Flathub. |

The module installs Flatseal, Warehouse, and Fedora Media Writer by default.
System-wide Flatpak applications are updated daily by a systemd timer,
independently of Nix rebuilds. GNOME Software (outside KDE) and Discover (on
KDE) also provide a graphical way to check for and install updates manually.
Declared applications are not pinned to specific commits, so updates are not
reverted on the next NixOS activation.
To update immediately from a terminal, run `sudo flatpak update --system`; use
GNOME Software or Discover for manual graphical updates.
Additional applications can be declared through the underlying nix-flatpak
interface:

```nix
services.flatpak.packages = [
  "org.gimp.GIMP"
  "com.usebottles.bottles"
];
```

Flatpak applications are sandboxed. Adjust permissions with Flatseal when an
application needs access beyond its defaults.

Applications sourced from versioned release bundles still require changing
their URL and hash in Nix. Fluxer's Flatpak reference has a Nix-pinned
reference-file hash, though the application payload itself is updated through
its remote.

Disable Flatpak when the host should only use declarative Nix packages:

```nix
features.flatpak.enable = false;
```

### AppImage

AppImage is a fallback for vendor binaries that are not packaged in Nixpkgs.
Prefer a Nix package or Flatpak when possible because AppImages have fewer
integration and update guarantees.

| Option                     | Default | Description                                |
| -------------------------- | ------- | ------------------------------------------ |
| `features.appimage.enable` | `true`  | Enable AppImage execution and integration. |

When enabled, put `.AppImage` files in `~/Applications`:

```nix
features.appimage.enable = true;
```

Disable AppImage support when all required applications are available as Nix
packages or Flatpaks:

```nix
features.appimage.enable = false;
```

### Compatibility Layer

The compatibility layer enables `nix-ld` for dynamically linked binaries that
expect a traditional Linux filesystem such as `/lib64` or `/usr/lib`. It is
useful for vendor tools, downloaded releases, and AppImages that do not work
with their bundled libraries. It does not turn an arbitrary binary into a
reproducible Nix package.

| Option                   | Default | Description                                         |
| ------------------------ | ------- | --------------------------------------------------- |
| `features.compat.enable` | `true`  | Enable `nix-ld` compatibility libraries and loader. |

Prefer packaging the application in Nix, or use Flatpak for a suitable desktop
application, before relying on `nix-ld`. Disable the layer when the system does
not need foreign dynamically linked binaries:

```nix
features.compat.enable = false;
```

## Shared Options

The options in this section adjust behavior shared by the enabled features. They
cover power, secrets, identity, appearance, locale, displays, input, and
applications.

### Idle / Power Management

Idle handling controls locking, display dimming, and suspend behavior for the
active desktop session.

| Option                         | Default | Description                                       |
| ------------------------------ | ------- | ------------------------------------------------- |
| `idle.timeouts.dimBattery`     | `120`   | Seconds before dimming on battery.                |
| `idle.timeouts.suspendBattery` | `300`   | Seconds before locking and suspending on battery. |
| `idle.timeouts.dimAc`          | `300`   | Seconds before dimming on AC.                     |
| `idle.timeouts.suspendAc`      | `1800`  | Seconds before locking and suspending on AC.      |

```nix
idle = {
  timeouts = {
    dimBattery = 120;
    suspendBattery = 300;
    dimAc = 300;
    suspendAc = 1800;
  };
};
```

### Hyprland Dim Settings

Hyprland can dim the display gradually. `stepPercent` controls each brightness
step and `stepDelay` controls the transition speed. These options apply to
Hyprland; KDE uses the shared idle timeouts above.

| Option                          | Default  | Description                                 |
| ------------------------------- | -------- | ------------------------------------------- |
| `idle.hypridle.dim.percent`     | `10`     | Target brightness when dimmed (%)           |
| `idle.hypridle.dim.stepPercent` | `5`      | Brightness step size for smooth dimming (%) |
| `idle.hypridle.dim.stepDelay`   | `"0.05"` | Delay between dim steps in seconds          |

```nix
idle = {
  hypridle = {
    dim = {
      percent = 10;
      stepPercent = 5;
      stepDelay = "0.05";
    };
  };
};
```

### SOPS Options

SOPS provides encrypted values to system and Home-Manager modules. Keep secret
values in the encrypted SOPS file and configure only paths and feature switches
in Nix.

| Option             | Default                          | Description                                                       |
| ------------------ | -------------------------------- | ----------------------------------------------------------------- |
| `sops.secretsFile` | `../../sops/sops.encrypted.yaml` | Path to encrypted SOPS secrets file (override for external repos) |

```nix
sops = {
  secretsFile = ./sops/sops.encrypted.yaml;
};
```

### User Options

These options describe the primary local user. Passwords and other sensitive
values are supplied through SOPS.

| Option                | Default                                  | Description                                                                                                                                                                                             |
| --------------------- | ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `user.name`           | `flake.primaryUser`                      | Primary username; the flake value is shared with Disko and home paths.                                                                                                                                  |
| `user.fullName`       | `"Samuel Oechsler"`                      | Full name                                                                                                                                                                                               |
| `user.email`          | `"samuel@oechsler.it"`                   | Email address                                                                                                                                                                                           |
| `user.icon`           | `.assets/sam-memoji.png`                 | Profile picture (SDDM)                                                                                                                                                                                  |
| `user.keys`           | `https://git.at.oechsler.it/samuel.keys` | URL or local file containing public SSH keys; `null` or `""` disables local key synchronization.                                                                                                        |
| `user.hashedPassword` | `"!"` (locked)                           | Local shadow password fallback; the runtime password is set from SOPS (`user/password`) when local password authentication is enabled. Can be overridden per-host with a hash (`mkpasswd -m yescrypt`). |
| `user.directories`    | `[ "repos" ]`                            | Extra directories to create in `~`                                                                                                                                                                      |

```nix
user = {
  fullName = "Example User";
  email = "user@example.org";
  keys = "https://git.example.org/user.keys";
  directories = [ "Projects" "Documents" ];
};
```

Set `user.keys` to a local public-key file when the keys should not be fetched
over the network. Set it to `null` or `""` when no local SSH keys should be
provided; agent keys can still be enabled independently.

### Theme Options

Theme options provide shared visual defaults for both supported desktop
sessions.

| Option                                   | Default              | Description                                                                                                                                                                          |
| ---------------------------------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `theme.catppuccin.flavor`                | `"mocha"`            | `"latte"` / `"frappe"` / `"macchiato"` / `"mocha"`                                                                                                                                   |
| `theme.catppuccin.accent`                | `"mauve"`            | Accent color (14 options: blue, flamingo, green, lavender, maroon, mauve, peach, pink, red, rosewater, sapphire, sky, teal, yellow)                                                  |
| `theme.scale`                            | `1.0`                | DPI / monitor scale factor                                                                                                                                                           |
| `theme.backgrounds.path`                 | `"nix-black-4k.png"` | Wallpaper filename in archive, direct path, or URL                                                                                                                                   |
| `theme.backgrounds.catppuccinize.enable` | `true`               | Apply Catppuccin color grading to wallpapers via gowall                                                                                                                              |
| `theme.backgrounds.catppuccinize.invert` | `false`              | Invert wallpaper colors before Catppuccin color mapping                                                                                                                              |
| `theme.backgrounds.catppuccinize.accent` | `[<system accent>]`  | Wallpaper accent colors for gowall LUT mapping. `null` = all 14 flavour accents; `["lavender"]` = single accent shaded 14 ways; `["blue" "lavender"]` = cycled accents, each shaded. |
| `theme.radius.small`                     | `6`                  | Border radius for small elements (progress bars)                                                                                                                                     |
| `theme.radius.default`                   | `16`                 | Border radius for windows/panels/notifications                                                                                                                                       |
| `theme.gaps.inner`                       | `8`                  | Gaps between windows                                                                                                                                                                 |
| `theme.gaps.outer`                       | `16`                 | Gaps at screen edges                                                                                                                                                                 |
| `theme.spacing.vertical`                 | `3`                  | Compact vertical spacing for bars and controls.                                                                                                                                      |
| `theme.spacing.workspace`                | `1`                  | Vertical inset for compact workspace buttons.                                                                                                                                        |
| `theme.spacing.workspaceHorizontal`      | `1.5`                | Horizontal inset for compact workspace buttons.                                                                                                                                      |
| `theme.spacing.compact`                  | `4`                  | Compact spacing for icons and small controls.                                                                                                                                        |
| `theme.spacing.control`                  | `8`                  | Spacing inside controls and list elements.                                                                                                                                           |
| `theme.spacing.module`                   | `10`                 | Outer spacing for standalone bar modules.                                                                                                                                            |
| `theme.spacing.content`                  | `16`                 | Spacing between content groups.                                                                                                                                                      |
| `theme.spacing.panel`                    | `18`                 | Padding for standalone panels and overlays.                                                                                                                                          |
| `theme.sizes.launcher`                   | `48`                 | Width of the Waybar launcher button.                                                                                                                                                 |
| `theme.alpha.container`                  | `0.92`               | Alpha for top-level UI containers.                                                                                                                                                   |
| `theme.alpha.surface`                    | `0.80`               | Alpha for secondary surfaces and previews.                                                                                                                                           |
| `theme.alpha.inactive`                   | `0.25`               | Alpha for inactive controls.                                                                                                                                                         |
| `theme.alpha.hover`                      | `0.15`               | Alpha for hovered controls.                                                                                                                                                          |
| `theme.alpha.active`                     | `0.30`               | Alpha for active controls.                                                                                                                                                           |
| `theme.alpha.border`                     | `0.50`               | Alpha for secondary borders.                                                                                                                                                         |
| `theme.alpha.selected`                   | `0.90`               | Alpha for selected controls.                                                                                                                                                         |
| `theme.alpha.highlight`                  | `0.40`               | Alpha for prominent hover and glow states.                                                                                                                                           |
| `theme.alpha.subtle`                     | `0.20`               | Alpha for subtle borders and shadows.                                                                                                                                                |
| `theme.border.width`                     | `2`                  | Window border width                                                                                                                                                                  |
| `theme.border.subtle`                    | `1`                  | Subtle border width for secondary controls.                                                                                                                                          |
| `theme.cursor.name`                      | auto                 | Cursor theme (`"Breeze_Light"` on latte, `"breeze_cursors"` otherwise)                                                                                                               |
| `theme.cursor.package`                   | `kdePackages.breeze` | Cursor theme package                                                                                                                                                                 |
| `theme.cursor.size`                      | `24`                 | Cursor size                                                                                                                                                                          |
| `theme.icons.name`                       | auto                 | Icon theme (`"Papirus-Light"` on latte, `"Papirus-Dark"` otherwise)                                                                                                                  |
| `theme.icons.package`                    | Catppuccin Papirus   | Icon theme package (always Catppuccin Papirus)                                                                                                                                       |
| `theme.wallpaperPath`                    | Generated            | Resolved wallpaper path.                                                                                                                                                             |
| `theme.blurredWallpaperPath`             | Generated            | Resolved blurred wallpaper path.                                                                                                                                                     |
| `theme.snowflakeCatppuccinized`          | Generated            | Resolved Catppuccin snowflake asset.                                                                                                                                                 |
| `theme.qtConfig`                         | Generated            | Resolved Qt configuration.                                                                                                                                                           |

```nix
theme = {
  catppuccin = {
    flavor = "mocha";
    accent = "lavender";
  };
  scale = 1.0;
  backgrounds = {
    path = "nix-black-4k.png";
    catppuccinize = {
      enable = true;
      invert = false;
      accent = [ "lavender" ];
    };
  };
  radius = {
    default = 16;
  };
  gaps = {
    inner = 8;
    outer = 16;
  };
  border = {
    width = 2;
    subtle = 1;
  };
  cursor = {
    size = 24;
  };
};
```

### Font Options

Font options are set in `configuration.nix` and shared with Home Manager.

| Option                | Default                     | Description                                                               |
| --------------------- | --------------------------- | ------------------------------------------------------------------------- |
| `fonts.monospace`     | `"JetBrainsMono Nerd Font"` | Monospace font (terminal, code editors, UI when `ui.style = "monospace"`) |
| `fonts.sansSerif`     | `"Noto Sans"`               | Sans-serif font (UI when `ui.style = "sans-serif"`)                       |
| `fonts.serif`         | `"Noto Serif"`              | Serif font (fontconfig default)                                           |
| `fonts.ui.style`      | `"monospace"`               | Font style for UI elements: `"monospace"` or `"sans-serif"`               |
| `fonts.ui.size`       | `11`                        | Default font size for UI elements                                         |
| `fonts.terminal.size` | `fonts.ui.size`             | Terminal (Kitty) size and closest packaged Linux-VT font size             |

```nix
fonts = {
  # Install the font package first.
  packages = [ pkgs.nerd-fonts.fira-code ];

  # Then select the installed families and sizes.
  monospace = "FiraCode Nerd Font";
  ui = {
    style = "sans-serif";
    size = 11;
  };
  terminal.size = 12;
};
```

### Locale Options

Locale options are set in `configuration.nix` and apply system-wide.

| Option            | Default           | Description                          |
| ----------------- | ----------------- | ------------------------------------ |
| `locale.timezone` | `"Europe/Berlin"` | Timezone                             |
| `locale.language` | `"de_DE.UTF-8"`   | System locale; German is the default |
| `locale.keyboard` | `"de"`            | Keyboard layout                      |

```nix
locale = {
  timezone = "Europe/Berlin";
  language = "de_DE.UTF-8";
  keyboard = "de";
};
```

### Display and Monitor Options

`displays` describes known outputs and their layout.
When `displays.monitors` is empty, desktop sessions use automatic layout
detection and `theme.scale`.

To inspect the current layout:

```bash
# Hyprland
hyprctl monitors

# KDE / generic
kscreen-doctor -o
```

```nix
displays = {
  defaults = {
    vrr = 2;
    hdr = 1;
  };
  monitors = [
    {
      name = "DP-1";
      width = 2560;
      height = 1440;
      refreshRate = 165;
      x = 0;
      y = 0;
      scale = 1.0;
      rotation = "normal";
      vrr = 2;
      hdr = 1;
    }
  ];
};
```

| Option                                   | Default       | Description                                                      |
| ---------------------------------------- | ------------- | ---------------------------------------------------------------- |
| `displays.defaults.vrr`                  | `2`           | Default VRR mode: `0` off, `1` always, `2` fullscreen/automatic  |
| `displays.defaults.hdr`                  | `1`           | Default HDR mode: `0` off, `1` Gamescope HDR, `2` desktop HDR    |
| `displays.defaultWorkspaceCount`         | `4`           | Default workspace group size for the Hyprland planner and Waybar |
| `displays.monitors`                      | `[]`          | Known outputs and their shared layout                            |
| `displays.monitors.*.name`               | required      | Connector name, for example `DP-1`, `HDMI-A-1`, or `eDP-1`       |
| `displays.monitors.*.make`               | `null`        | Optional manufacturer, used for stable output identification     |
| `displays.monitors.*.model`              | `null`        | Optional model, used for stable output identification            |
| `displays.monitors.*.serial`             | `null`        | Optional serial number, used for stable output identification    |
| `displays.monitors.*.edidHash`           | `null`        | Optional EDID identifier, used by SDDM for exact output matching |
| `displays.monitors.*.width`              | `1920`        | Horizontal resolution                                            |
| `displays.monitors.*.height`             | `1080`        | Vertical resolution                                              |
| `displays.monitors.*.refreshRate`        | `60`          | Refresh rate in Hz                                               |
| `displays.monitors.*.x`                  | `0`           | Horizontal position                                              |
| `displays.monitors.*.y`                  | `0`           | Vertical position                                                |
| `displays.monitors.*.scale`              | `theme.scale` | Output scale factor                                              |
| `displays.monitors.*.rotation`           | `"normal"`    | Rotation: `"normal"`, `"90"`, `"180"`, or `"270"`                |
| `displays.monitors.*.vrr`                | `0`           | Output VRR mode                                                  |
| `displays.monitors.*.hdr`                | `0`           | Output HDR mode                                                  |
| `displays.monitors.*.hdrSdrMaxLuminance` | `450`         | SDR white level in nits for HDR output conversion                |
| `displays.monitors.*.workspaces`         | `[]`          | Optional Hyprland workspace assignment for this monitor          |

`workspaces` assigns workspaces to a monitor in Hyprland; Waybar reflects that
assignment. `defaultWorkspaceCount` supplies the default workspace group size
for monitors without an explicit list.

The same layout is used by the supported desktop sessions. Leave `monitors`
empty to let the desktop detect connected displays automatically.

### Input Options

Input settings define the default pointer and touchpad behavior shared by
Hyprland and KDE. They are intentionally small; device-specific settings are
handled by the desktop session when it starts.

| Option                         | Default | Description                                     |
| ------------------------------ | ------- | ----------------------------------------------- |
| `input.mouse.naturalScroll`    | `true`  | Use natural (reversed) scrolling for mice.      |
| `input.touchpad.naturalScroll` | `true`  | Use natural (reversed) scrolling for touchpads. |

```nix
input = {
  mouse = {
    naturalScroll = true;
  };
  touchpad = {
    naturalScroll = true;
  };
};
```

On KDE, touchpad settings are detected and applied per device during session
startup.

### Autostart Apps

Feature modules add their own entries when enabled; custom entries can be added
to the same list.

| Option           | Default           | Description                                             |
| ---------------- | ----------------- | ------------------------------------------------------- |
| `autostart.apps` | Feature-dependent | Applications started when the graphical session begins. |

```nix
autostart = {
  apps = [
    {
      name = "Example App";
      exec = "example-app";
    }
  ];
};
```

The default list is extended by feature toggles:

- `features.apps.enable` adds Proton Pass and Vesktop; with
  `features.flatpak.enable`, it also starts Fluxer at login
- `features.gaming.enable` adds Steam
- `features.tailscale.enable` adds Trayscale

Each entry contains a display `name` and an `exec` command.

## System Requirements

The installer manages the main disk from the selected host features. Users do
not need to maintain the EFI, partition, encryption, or Btrfs subvolume layout
by hand. The relevant choices are:

- `features.encryption.enable` selects encrypted or unencrypted root storage.
- `features.impermanence.enable` selects `/persist` or `/var` for persistent state.
- `features.snapshots.enable` creates snapshot storage.
- Enabled applications add only the data areas they need.

Changing these options affects the layout used by a new installation. The
configuration remains declarative; do not change the main disk manually in a
host file.

For example, to use a traditional persistent root without encryption:

```nix
features = {
  # Traditional persistent root (no rollback)
  impermanence = {
    enable = false;
  };

  # Unencrypted disk (not recommended for laptops)
  encryption = {
    enable = false;
  };
};
```

See [INSTALL.md](INSTALL.md#additional-disks) for the additional-disk example.
