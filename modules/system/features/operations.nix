# Infrastructure and operations feature options.

{ config, lib, ... }:

{
  options.features.ops = {
    enable = (lib.mkEnableOption "operations tools") // {
      default = true;
    };
    kubernetes = {
      enable = (lib.mkEnableOption "Kubernetes tools and k9s") // {
        default = config.features.ops.enable;
      };
      clusters = lib.mkOption {
        type = lib.types.listOf (
          lib.types.submodule {
            options = {
              name = lib.mkOption {
                type = lib.types.str;
                description = "Cluster name (used as context name)";
              };
              server = lib.mkOption {
                type = lib.types.str;
                description = "Kubernetes API server URL (e.g., https://k3s.example.com:6443)";
              };
              caData = lib.mkOption {
                type = lib.types.str;
                description = "Base64-encoded CA certificate for the cluster";
              };
              namespace = lib.mkOption {
                type = lib.types.str;
                default = "default";
                description = "Default namespace for this context";
              };
              user = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = "oidc";
                description = "User name for this context (null for no user entry)";
              };
              oidc = {
                issuerUrl = lib.mkOption {
                  type = lib.types.str;
                  description = "OIDC issuer URL";
                };
                clientId = lib.mkOption {
                  type = lib.types.str;
                  description = "OIDC client ID";
                };
                extraScopes = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  default = [
                    "email"
                    "groups"
                  ];
                  description = "Additional OIDC scopes to request";
                };
              };
            };
          }
        );
        default = [ ];
        description = "List of Kubernetes clusters with OIDC authentication";
      };
      defaultContext = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Default Kubernetes context (empty = first cluster)";
      };
    };
  };
}
