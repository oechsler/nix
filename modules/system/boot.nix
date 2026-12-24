# Boot Configuration
#
# This module configures the boot process and kernel:
# - Kernel selection (CachyOS optimized or latest nixpkgs kernel)
# - systemd-boot bootloader with EFI support
# - Plymouth boot splash (when desktop is enabled)
# - Silent boot (minimal boot messages)
#
# Configuration:
#   features.kernel = "cachyos";        # Options: cachyos, cachyos-v3, cachyos-v4, cachyos-lts, default, default-lts
#
# Boot behavior:
# - Configuration limit: Keep last 10 boot entries
# - Boot timeout: 0 seconds (instant boot to default)
# - Desktop mode: Silent boot with Plymouth splash screen
# - No bootloader editor access (security)

{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.features.kernel;
  kernelMap = {
    "cachyos" = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
    "cachyos-v3" = pkgs.cachyosKernels.linuxPackages-cachyos-latest-x86_64-v3;
    "cachyos-v4" = pkgs.cachyosKernels.linuxPackages-cachyos-latest-x86_64-v4;
    "cachyos-lts" = pkgs.cachyosKernels.linuxPackages-cachyos-lts;
    "default" = pkgs.linuxPackages_latest;
    "default-lts" = pkgs.linuxPackages;
  };
in
{
  options.features.kernel = lib.mkOption {
    type = lib.types.enum [
      "cachyos"
      "cachyos-v3"
      "cachyos-v4"
      "cachyos-lts"
      "default"
      "default-lts"
    ];
    default = "cachyos";
    description = "Kernel variant (CachyOS variants or latest/LTS nixpkgs kernel)";
  };

  config = lib.mkMerge [
    {
      boot = {
        kernelPackages = kernelMap.${cfg};

        loader = {
          systemd-boot = {
            enable = true;
            editor = false;
            configurationLimit = 10;
          };
          efi.canTouchEfiVariables = true;
          timeout = 0;
        };

        # Bump inotify limits for dev tooling (LSP servers, file watchers, etc.).
        # Default 8192 is far too low for modern projects.
        # NOTE: nvim-tree ENOSPC was a btrfs/libuv bug, not an inotify limit issue.
        kernel.sysctl = {
          "fs.inotify.max_user_watches" = 524288;
          "fs.inotify.max_user_instances" = 512;
        };
      };

      # Cgroup-aware inotify limit for user sessions (systemd path units, etc.)
      systemd.settings.Manager.DefaultMemoryInotifyMax = "524288";
    }

    (lib.mkIf
      (
        lib.attrNames config.boot.initrd.luks.devices != [ ]
        && config.features.encryption.unlockMethod == "yubikey"
      )
      {
        # Load USB HID before systemd-cryptsetup scans for FIDO2 devices.
        # Otherwise a YubiKey can appear after the LUKS prompt has already timed out.
        boot.initrd.kernelModules = [
          "usbhid"
          "hid_generic"
        ];
      }
    )

    (lib.mkIf config.features.desktop.enable {
      boot = {
        plymouth.enable = true;

        # Load the display driver in the initrd so Plymouth takes over from
        # the firmware framebuffer at the monitor's native EDID mode.
        initrd.kernelModules =
          lib.optionals (config.features.hardware.gpu == "amd") [
            "amdgpu"
          ]
          ++ lib.optionals (config.features.hardware.gpu == "intel") [
            "i915"
          ];

        # Silent boot
        consoleLogLevel = 0;
        kernelParams = [
          "quiet"
          "splash"
          "boot.shell_on_fail"
          "loglevel=3"
          "rd.systemd.show_status=false"
          "rd.udev.log_level=3"
          "udev.log_priority=3"
        ];
      };
      catppuccin.plymouth.enable = false;
    })
  ];
}
