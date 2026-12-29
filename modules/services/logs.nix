## To-Do
# Setup a module setting for log file collection
# Create and export dashboards to

{
  config,
  lib,
  vars,
  pkgs,
  ...
}:
with lib;
let
  mod = config.modules.logs;
  pubUrl = "https://${mod.proxy.domain}.${vars.sld}.${vars.tld}";
  url = if mod.proxy.public then pubUrl else "logs.local";
in
{
  options.modules.logs.settings = {
    alloyPort = mkOption { default = null; };
    lokiPort = mkOption { default = null; };
    prometheusPort = mkOption { default = null; };
  };

  config = mkIf mod.enable {
    services.grafana = {
      enable = true;
      declarativePlugins = with pkgs.grafanaPlugins; [
        grafana-piechart-panel
        prometheus
        loki
      ];

      settings = {
        server = {
          http_addr = "127.0.0.1";
          http_port = mod.proxy.port;
          enforce_domain = false; # let local
          enable_gzip = true;
          domain = url;
          root_url = url;
        };
        security.secret_key = "$__file{${config.age.secrets."logs_secret_key".path}}";
        ## OAuth
        "auth.generic_oauth" =
          let
            ac = config.modules.authentik.proxy;
            authentikUrl = "https://${ac.domain}.${vars.sld}.${vars.tld}";
          in
          {
            enabled = true;
            name = "Authentik";
            client_id = "$__file{${config.age.secrets."authentik-client-id-logging".path}}";
            client_secret = "$__file{${config.age.secrets."authentik-client-secret-logging".path}}";
            scopes = [
              "openid"
              "email"
              "profile"
              "groups"
            ];
            auth_url = "${authentikUrl}/application/o/authorize/";
            token_url = "${authentikUrl}/application/o/token/";
            api_url = "${authentikUrl}/application/o/userinfo/";
            # Make all oauth users admins
            role_attribute_path = "contains(groups[*], 'authentik Admins') && 'Admin' || 'Viewer'";
            allow_assign_grafana_admin = true;
          };
        auth = {
          disable_login_form = true;
        };
        "auth.anonymous" = {
          enabled = false;
        };
        "auth.basic" = {
          enabled = false;
        };
      };

      provision = {
        enable = true;
        datasources.settings.datasources = [
          {
            name = "Loki";
            type = "loki";
            url = "http://127.0.0.1:${toString mod.settings.lokiPort}";
            isDefault = true;
            editable = false;
          }
          {
            name = "Prometheus";
            type = "prometheus";
            url = "http://127.0.0.1:${toString mod.settings.prometheusPort}";
            editable = false;
          }
        ];
        # This is dumb
        # datasources.settings.deleteDatasources = [
        #   {
        #     name = "Alloy";
        #     orgId = 1;
        #   }
        # ];
      };
    };

    ## Loki # Log Data Aggerget
    services.loki = {
      enable = true;
      configuration = {
        auth_enabled = false;

        server = {
          http_listen_port = mod.settings.lokiPort;
          grpc_listen_port = 9096;
        };

        common = {
          path_prefix = "/tmp/loki";
          storage = {
            filesystem = {
              chunks_directory = "/tmp/loki/chunks";
              rules_directory = "/tmp/loki/rules";
            };
          };
          replication_factor = 1;
          ring = {
            instance_addr = "127.0.0.1";
            kvstore = {
              store = "inmemory";
            };
          };
        };

        schema_config = {
          configs = [
            {
              from = "2024-04-01";
              store = "tsdb";
              object_store = "filesystem";
              schema = "v13";
              index = {
                prefix = "index_";
                period = "24h";
              };
            }
          ];
        };

        ruler = {
          alertmanager_url = "http://127.0.0.1:9093";
        };

        compactor = {
          retention_enabled = true;
          delete_request_store = "filesystem";
        };

        limits_config = {
          deletion_mode = "filter-and-delete";
        };
      };
    };

    ## Prometheus
    services.prometheus = {
      enable = true;
      port = mod.settings.prometheusPort;

      exporters = {
        node = {
          enable = true;
          enabledCollectors = [
            # Only need to define non defaults
            "systemd"
          ];
          disabledCollectors = [
            "timex"
            "mdadm"
          ];
        };
      };

      scrapeConfigs = [
        {
          job_name = "node";
          static_configs = [
            {
              targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.node.port}" ];
            }
          ];
        }
      ];

    };

    ## Alloy # data puller
    services.alloy = {
      enable = true;
      extraFlags = [ "--server.http.listen-addr=127.0.0.1:${toString mod.settings.alloyPort}" ];
    };
    environment.etc."alloy/config.alloy".text = ''
      loki.relabel "journal" {
        forward_to = []

        rule {
          source_labels = ["__journal__systemd_unit"]
          regex = "(.*)\\.service"
          target_label = "service"
        }

        rule {
          source_labels = ["__journal__hostname"]
          target_label  = "hostname"
        }
      }

      loki.source.journal "read"  {
        forward_to    = [loki.write.endpoint.receiver]
        relabel_rules = loki.relabel.journal.rules
        labels        = {component = "loki.source.journal"}
      }

      loki.write "endpoint" {
        endpoint {
          url = "http://127.0.0.1:${toString mod.settings.lokiPort}/loki/api/v1/push"
        }
      }
    '';
  };
}
