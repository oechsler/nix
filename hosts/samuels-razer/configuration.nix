# samuels-razer Host Configuration
#
# Razer Blade Stealth 13 (2018, RZ09-02393) laptop configuration.
#
# Hardware:
# - Intel Core i7-8550U (Kaby Lake-R) + Intel UHD Graphics 620
# - 16 GB LPDDR3-1866 (soldered)
# - 13.3" QHD+ display (3200x1800 @ 60Hz, 1.6x scaling, eDP-1)
#
# Features:
# - Hyprland desktop with laptop/battery-aware defaults
# - Gaming disabled (not primary gaming machine)
# - Smaller terminal font (10pt for high DPI screen)
#
# Differences from samuels-terra:
# - Single internal display vs dual external
# - Hyprland with a single internal display
# - No gaming support
# - Default idle timeouts (shorter, battery-aware)
#
# Shared configuration:
# - Primary username comes from flake.primaryUser; do not duplicate it here.
# - Common feature overrides are documented in the repository README.
# - Disko keeps Steam, Nextcloud, and SMB data in persistent subvolumes.

{ ... }:

{

  imports = [
    ./disko.nix
    ./hardware-configuration.nix

    ../../modules
  ];

  networking.hostName = "samuels-razer";
  theme.catppuccin.accent = "lavender";

  #===========================
  # Host-specific Overrides
  #===========================
  theme.backgrounds = {
    path = "Forma_6k_6.png";
    catppuccinize.accent = null;
  };

  displays.monitors = [
    {
      name = "eDP-1";
      make = "Sharp Corporation";
      model = "LQ133Z1JW26";
      width = 3200;
      height = 1800;
      refreshRate = 60;
      scale = 1.6;
    }
  ];
  displays.defaults = {
    vrr = 0;
    hdr = 0;
  };

  features = {
    # --- Hardware & Kernel ---
    kernel = "cachyos-v3"; # Intel Core i7-8550U (Kaby Lake-R) — x86_64-v3 optimized build
    hardware = {
      formFactor = "laptop";
      cpu = "intel"; # Intel Core i7-8550U (Kaby Lake-R)
      gpu = "intel"; # Intel UHD Graphics 620
    };

    # --- Boot & Security ---
    # secureBoot.enable is NOT set — Razer BIOS does not reliably support custom key enrollment.
    # YubiKey-backed LUKS provides the primary boot-time security on this machine.
    encryption.unlockMethod = "yubikey";
    auth.yubikey.enable = true;

    # --- Networking ---
    wifi.networks = [
      {
        name = "home";
        ssid = "Oechsler!Box";
      }
    ];

    # --- System Services ---
    smb.shares = [
      {
        name = "personal-drive";
        label = "Personal-drive";
        path = "//unas.srv.oechsler.it/Personal-drive";
      }
      {
        name = "pika";
        label = "Pika";
        path = "//unas.srv.oechsler.it/Pika";
      }
    ];

    # --- Desktop & UI ---
    desktop = {
      login = "greeter";
      fileManager = "terminal";
    };
    # --- Virtualisation ---
    virtualisation.vm.enable = false;

    # --- Gaming ---
    gaming.enable = false;

    # --- Operations Tools ---
    ops = {
      kubernetes = {
        defaultContext = "k3s.oechsler.it";
        clusters = [
          {
            name = "k3s.oechsler.it";
            server = "https://k3s.oechsler.it:6443";
            caData = "LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUJlRENDQVIyZ0F3SUJBZ0lCQURBS0JnZ3Foa2pPUFFRREFqQWpNU0V3SHdZRFZRUUREQmhyTTNNdGMyVnkKZG1WeUxXTmhRREUzT1RjeE1qUTJNVEl3SGhjTk1qWXhNakV6TURBeE5qVXlXaGNOTXpZeE1qRXdNREF4TmpVeQpXakFqTVNFd0h3WURWUVFEREJock0zTXRjMlZ5ZG1WeUxXTmhRREUzT1RjeE1qUTJNVEl3V1RBVEJnY3Foa2pPClBRSUJCZ2dxaGtqT1BRTUJCd05DQUFURGFobVpZbXF2TWVEb3ZkQmV6bjNyQ2FRMGpqRTJuWm1mT2NxaGk3bjcKZ1kyc0ZxdlMyakEvRFcvYk9iNWdzR0RIZkNSYkxLdUVPYlQ0VFFKUktiN1hvMEl3UURBT0JnTlZIUThCQWY4RQpCQU1DQXFRd0R3WURWUjBUQVFIL0JBVXdBd0VCL3pBZEJnTlZIUTRFRmdRVUVoWDVSRmJBNDRxeC9VSXREaVhYClNLK2N0Wkl3Q2dZSUtvWkl6ajBFQXdJRFNRQXdSZ0loQU1BSlhYd1hON2V4dHhDZS9sZ1VySWgwRTh1Tmg5L3oKRm1Wa1VZQnlTSzJJQWlFQTJqSTRVQ2srSEtYUDJvaVR3dlZjaEd4OUxnb3RQa0RjS09wQW0wZDJnNWs9Ci0tLS0tRU5EIENFUlRJRklDQVRFLS0tLS0K";
            namespace = "default";
            oidc = {
              issuerUrl = "https://id.at.oechsler.it";
              clientId = "f18b9f65-0a3c-4fea-ace3-73954937bcd1";
            };
          }
        ];
      };
    };

    # --- Applications ---
  };

  fonts.terminal.size = 10;

  system.stateVersion = "25.11";
}
