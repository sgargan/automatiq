local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local deployment = k.apps.v1.deployment;
local container = k.core.v1.container;
local port = k.core.v1.containerPort;
local envVar = k.core.v1.envVar;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'homeassistant',
    local labels = { 'app.kubernetes.io/name': name },
    local configVolumeName = 'ha-config',
    local ha = config.ha,

    deployment: deployment.new(
            name=name,
            replicas=1,
            containers=[
              container.new(name, ha.image)
              + container.withPorts([port.newNamed(ha.port, 'http')])
              + container.withEnv([
                envVar.new('N8N_WEBHOOK_BASE', config.serviceUrl(config.n8n)),
              ])
              + container.withVolumeMounts([
                volumeMount.new(configVolumeName, '/config'),
                volumeMount.new('ha-configmap', '/config/configuration.yaml')
                + volumeMount.withSubPath('configuration.yaml'),
              ])
              + container.securityContext.withPrivileged(false)
              + container.resources.withRequests({ cpu: '200m', memory: '512Mi' })
              + container.resources.withLimits({ cpu: '1000m', memory: '1Gi' }),
            ],
          )
          + deployment.metadata.withNamespace(ha.namespace)
          + deployment.metadata.withLabels(labels)
          + deployment.spec.selector.withMatchLabels(labels)
          + deployment.spec.template.metadata.withLabels(labels)
          + deployment.spec.template.spec.withVolumes([
            volume.fromPersistentVolumeClaim(configVolumeName, name),
            volume.fromConfigMap('ha-configmap', name + '-config'),
          ]),
  },
}
