local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local deployment = k.apps.v1.deployment;
local container = k.core.v1.container;
local port = k.core.v1.containerPort;
local envVar = k.core.v1.envVar;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'n8n',
    local labels = { 'app.kubernetes.io/name': name },
    local dataVolumeName = 'n8n-data',
    local n8n = config.n8n,

    deployment: deployment.new(
                  name=name,
                  replicas=1,
                  containers=[
                    container.new(name, n8n.image)
                    + container.withPorts([port.newNamed(n8n.port, 'http')])
                    + container.withEnv([
                      envVar.new('N8N_HOST', '0.0.0.0'),
                      envVar.new('N8N_PORT', '%d' % n8n.port),
                      envVar.new('N8N_PROTOCOL', 'http'),
                      // Externally reachable URL n8n uses when registering webhooks.
                      envVar.new('WEBHOOK_URL', n8n.webhookBaseUrl),
                      envVar.new('N8N_WEBHOOK_BASE_URL', n8n.webhookBaseUrl),
                      envVar.new('HA_BASE_URL', config.serviceUrl(config.ha)),
                      envVar.new('GENERIC_TIMEZONE', 'Europe/Dublin'),
                      envVar.new('N8N_RUNNERS_ENABLED', 'true'),
                      envVar.new('N8N_METRICS', 'true'),
                      envVar.new('N8N_METRICS_INCLUDE_QUEUE_METRICS', 'true'),
                    ])
                    + container.withVolumeMounts([
                      volumeMount.new(dataVolumeName, '/home/node/.n8n'),
                    ])
                    + container.resources.withRequests({ cpu: '100m', memory: '256Mi' })
                    + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                  ],
                )
                + deployment.metadata.withNamespace(n8n.namespace)
                + deployment.metadata.withLabels(labels)
                + deployment.spec.selector.withMatchLabels(labels)
                + deployment.spec.template.metadata.withLabels(labels)
                + deployment.spec.template.spec.withVolumes([
                  volume.fromPersistentVolumeClaim(dataVolumeName, name),
                ]),
  },
}
