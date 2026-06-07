local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local deployment = k.apps.v1.deployment;
local container = k.core.v1.container;
local port = k.core.v1.containerPort;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'victoriametrics',
    local labels = { 'app.kubernetes.io/name': name },
    local dataVolumeName = 'vm-data',
    local configVolumeName = 'vm-config',
    local vm = config.vm,

    vmDeployment: deployment.new(
                    name=name,
                    replicas=1,
                    containers=[
                      container.new(name, vm.image)
                      + container.withArgs([
                        '-storageDataPath=/victoria-metrics-data',
                        '-promscrape.config=/etc/vm/scrape.yaml',
                        '-httpListenAddr=:%d' % vm.port,
                        '-retentionPeriod=1',
                      ])
                      + container.withPorts([port.newNamed(vm.port, 'http')])
                      + container.withEnv([
                        // Injected from ha-prometheus-token secret; expanded in scrape.yaml as %{HA_PROMETHEUS_TOKEN}.
                        {
                          name: 'HA_PROMETHEUS_TOKEN',
                          valueFrom: { secretKeyRef: { name: 'ha-prometheus-token', key: 'token' } },
                        },
                      ])
                      + container.withVolumeMounts([
                        volumeMount.new(dataVolumeName, '/victoria-metrics-data'),
                        volumeMount.new(configVolumeName, '/etc/vm'),
                      ])
                      + container.resources.withRequests({ cpu: '100m', memory: '256Mi' })
                      + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                    ],
                  )
                  + deployment.metadata.withNamespace(vm.namespace)
                  + deployment.metadata.withLabels(labels)
                  + deployment.spec.selector.withMatchLabels(labels)
                  + deployment.spec.template.metadata.withLabels(labels)
                  + deployment.spec.template.spec.withVolumes([
                    volume.fromPersistentVolumeClaim(dataVolumeName, name),
                    volume.fromConfigMap(configVolumeName, 'victoriametrics-config'),
                  ]),
  },
}
