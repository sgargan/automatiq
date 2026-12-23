local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local configMap = k.core.v1.configMap;

{
  new(config):: {
    grafanaDatasources: configMap.new('grafana-datasources', {
                          'datasources.yaml': std.manifestYamlDoc({
                            apiVersion: 1,
                            datasources: [
                              {
                                name: 'VictoriaMetrics',
                                type: 'victoriametrics-metrics-datasource',
                                url: 'http://' + config.serviceUrl(config.vm),
                                isDefault: true,
                                access: 'proxy',
                              },
                              {
                                name: 'VictoriaLogs',
                                type: 'victoriametrics-logs-datasource',
                                url: 'http://' + config.serviceUrl(config.vl),
                                access: 'proxy',
                              },
                            ],
                          }),
                        })
                        + configMap.metadata.withNamespace(config.grafana.namespace),
  },
}
