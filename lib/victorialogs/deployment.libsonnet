local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local deployment = k.apps.v1.deployment;
local container = k.core.v1.container;
local port = k.core.v1.containerPort;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'victorialogs',
    local labels = { 'app.kubernetes.io/name': name },
    local vl = config.vl,

    vlDeployment: deployment.new(
                    name=name,
                    replicas=1,
                    containers=[
                      container.new(name, vl.image)
                      + container.withArgs([
                        '-storageDataPath=/victoria-logs-data',
                        '-httpListenAddr=:%d' % vl.port,
                        '-retentionPeriod=7d',
                      ])
                      + container.withPorts([port.newNamed(vl.port, 'http')])
                      + container.withVolumeMounts([
                        volumeMount.new('vl-data', '/victoria-logs-data'),
                      ])
                      + container.resources.withRequests({ cpu: '100m', memory: '256Mi' })
                      + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                    ],
                  )
                  + deployment.metadata.withNamespace(vl.namespace)
                  + deployment.metadata.withLabels(labels)
                  + deployment.spec.selector.withMatchLabels(labels)
                  + deployment.spec.template.metadata.withLabels(labels)
                  + deployment.spec.template.spec.withVolumes([
                    volume.fromPersistentVolumeClaim('vl-data', name),
                  ]),
  },
}
