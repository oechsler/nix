# Desktop application feature options.

{ config, lib, ... }:

{
  options.features.apps = {
    enable = (lib.mkEnableOption "desktop applications (Discord, Spotify, etc.)") // {
      default = config.features.hardware.formFactor != "headless";
    };

    nextcloud = {
      enable = (lib.mkEnableOption "Nextcloud client") // {
        default = config.features.apps.enable;
      };
    };
  };
}
