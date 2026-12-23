local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local plugins = import './plugins.libsonnet';

local deployment = k.apps.v1.deployment;
local container = k.core.v1.container;
local port = k.core.v1.containerPort;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'grafana',
    local labels = { 'app.kubernetes.io/name': name },
    local grafana = config.grafana,

    grafanaDeployment: deployment.new(
                         name=name,
                         replicas=1,
                         containers=[
                           container.new(name, grafana.image)
                           + container.withPorts([port.newNamed(grafana.port, 'http')])
                           + container.withEnv([
                             { name: 'GF_PATHS_PROVISIONING', value: '/etc/grafana/provisioning' },
                             { name: 'GF_AUTH_ANONYMOUS_ENABLED', value: 'true' },
                             { name: 'GF_AUTH_ANONYMOUS_ORG_ROLE', value: 'Admin' },
                             { name: 'GF_AUTH_DISABLE_LOGIN_FORM', value: 'true' },
                             plugins.installEnv,
                           ])
                           + container.withVolumeMounts([
                             volumeMount.new('datasources', '/etc/grafana/provisioning/datasources'),
                           ])
                           + container.resources.withRequests({ cpu: '100m', memory: '128Mi' })
                           + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                         ],
                       )
                       + deployment.metadata.withNamespace(grafana.namespace)
                       + deployment.metadata.withLabels(labels)
                       + deployment.spec.selector.withMatchLabels(labels)
                       + deployment.spec.template.metadata.withLabels(labels)
                       + deployment.spec.template.spec.withVolumes([
                         volume.fromConfigMap('datasources', 'grafana-datasources'),
                       ]),
  },
}
