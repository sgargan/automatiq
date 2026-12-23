// Workflow definitions shipped as a ConfigMap and imported via `n8n import:workflow`.
// Add entries to `workflows` below — each key becomes a file in the ConfigMap.
local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local configMap = k.core.v1.configMap;
local job = k.batch.v1.job;
local container = k.core.v1.container;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

// Inline n8n workflow JSON. Stable `id` values mean re-import updates in place.
local workflows = {
  'ha-ping.json': {
    name: 'Home Assistant Ping',
    id: 'ha-ping',
    active: false,
    settings: { executionOrder: 'v1' },
    meta: { templateCredsSetupCompleted: true },
    nodes: [
      {
        id: 'manual-trigger',
        name: 'Manual Trigger',
        type: 'n8n-nodes-base.manualTrigger',
        typeVersion: 1,
        position: [0, 0],
        parameters: {},
      },
      {
        id: 'ha-api',
        name: 'HA API',
        type: 'n8n-nodes-base.httpRequest',
        typeVersion: 4.2,
        position: [220, 0],
        parameters: {
          method: 'GET',
          // HA_BASE_URL is host:port (see deployment.libsonnet).
          url: "={{ 'http://' + $env.HA_BASE_URL + '/api/' }}",
          options: {},
        },
      },
    ],
    connections: {
      'Manual Trigger': {
        main: [[{ node: 'HA API', type: 'main', index: 0 }]],
      },
    },
  },
};

local workflowFiles = {
  [filename]: std.manifestJsonEx(workflows[filename], '  ')
  for filename in std.objectFields(workflows)
};

{
  new(config):: {
    local n8n = config.n8n,
    local name = 'n8n-workflows',
    local dataVolumeName = 'n8n-data',
    local workflowsVolumeName = 'workflows',
    local workflowsMount = '/workflows',
    // Content hash in the Job name so tanka creates a new Job when workflows change
    // (Job specs are immutable once created).
    local contentHash = std.substr(std.md5(std.toString(workflowFiles)), 0, 8),
    local jobName = 'n8n-import-workflows-%s' % contentHash,
    local labels = {
      'app.kubernetes.io/name': name,
      'app.kubernetes.io/component': 'workflow-import',
    },

    workflowsConfigMap: configMap.new(name, workflowFiles)
                        + configMap.metadata.withNamespace(n8n.namespace)
                        + configMap.metadata.withLabels(labels),

    importWorkflowsJob: job.new(jobName)
                        + job.metadata.withNamespace(n8n.namespace)
                        + job.metadata.withLabels(labels)
                        + job.metadata.withAnnotations({
                          'automatiq/workflows-hash': contentHash,
                        })
                        + job.spec.withBackoffLimit(6)
                        + job.spec.withTtlSecondsAfterFinished(600)
                        + job.spec.template.metadata.withLabels(labels)
                        + job.spec.template.spec.withRestartPolicy('OnFailure')
                        + job.spec.template.spec.withVolumes([
                          volume.fromPersistentVolumeClaim(dataVolumeName, n8n.name),
                          volume.fromConfigMap(workflowsVolumeName, name),
                        ])
                        + job.spec.template.spec.withContainers([
                          container.new('import', n8n.image)
                          + container.withCommand(['/bin/sh', '-c'])
                          + container.withArgs([|||
                            set -eu
                            echo "Waiting for n8n database..."
                            i=0
                            while [ ! -f /home/node/.n8n/database.sqlite ]; do
                              i=$((i + 1))
                              if [ "$i" -gt 60 ]; then
                                echo "Timed out waiting for /home/node/.n8n/database.sqlite" >&2
                                exit 1
                              fi
                              sleep 2
                            done
                            echo "Importing workflows from %(mount)s..."
                            n8n import:workflow --separate --input=%(mount)s
                            echo "Import complete."
                          ||| % { mount: workflowsMount }])
                          + container.withVolumeMounts([
                            volumeMount.new(dataVolumeName, '/home/node/.n8n'),
                            volumeMount.new(workflowsVolumeName, workflowsMount)
                            + volumeMount.withReadOnly(true),
                          ])
                          + container.resources.withRequests({ cpu: '50m', memory: '128Mi' })
                          + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                        ]),
  },
}
