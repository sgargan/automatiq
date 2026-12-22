local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local daemonSet = k.apps.v1.daemonSet;
local container = k.core.v1.container;
local configMap = k.core.v1.configMap;
local volume = k.core.v1.volume;
local volumeMount = k.core.v1.volumeMount;

{
  new(config):: {
    local name = 'vector',
    local labels = { 'app.kubernetes.io/name': name },
    local vl = config.vl,
    local vlEndpoint = 'http://victorialogs.%s.svc.cluster.local:%d/insert' % [vl.namespace, vl.port],

    vectorServiceAccount: {
      apiVersion: 'v1',
      kind: 'ServiceAccount',
      metadata: { name: name, namespace: vl.namespace },
    },

    vectorClusterRole: {
      apiVersion: 'rbac.authorization.k8s.io/v1',
      kind: 'ClusterRole',
      metadata: { name: name },
      rules: [{
        apiGroups: [''],
        resources: ['pods', 'nodes', 'namespaces', 'endpoints'],
        verbs: ['get', 'list', 'watch'],
      }],
    },

    vectorClusterRoleBinding: {
      apiVersion: 'rbac.authorization.k8s.io/v1',
      kind: 'ClusterRoleBinding',
      metadata: { name: name },
      roleRef: {
        apiGroup: 'rbac.authorization.k8s.io',
        kind: 'ClusterRole',
        name: name,
      },
      subjects: [{ kind: 'ServiceAccount', name: name, namespace: vl.namespace }],
    },

    vectorConfig: configMap.new(name + '-config', {
                    'vector.toml': |||
                      [sources.kubernetes_logs]
                      type = "kubernetes_logs"
                      glob_minimum_cooldown_ms = 1000

                      [api]
                      enabled = true
                      address = "0.0.0.0:8686"

                      [transforms.clean]
                      type = "remap"
                      inputs = ["kubernetes_logs"]
                      source = '''
                        parsed, err = parse_json(.message)
                        if err == null {
                          .message = string(parsed.message) ?? string(parsed.msg) ?? string(parsed.log) ?? .message
                          .structured = parsed
                        }
                        .message = strip_ansi_escape_codes(string(.message) ?? "")
                        ._msg = .message
                      '''

                      [sinks.victorialogs]
                      type = "loki"
                      inputs = ["clean"]
                      endpoint = "%(endpoint)s"

                      [sinks.victorialogs.labels]
                      pod = "{{ kubernetes.pod_name }}"
                      namespace = "{{ kubernetes.pod_namespace }}"
                      container = "{{ kubernetes.container_name }}"
                      node = "{{ kubernetes.pod_node_name }}"

                      [sinks.victorialogs.request]
                      headers = {"VictoriaLogs-Stream-Fields" = "namespace,pod,container,node"}

                      [sinks.victorialogs.encoding]
                      codec = "text"
                    ||| % { endpoint: vlEndpoint },
                  })
                  + configMap.metadata.withNamespace(vl.namespace),

    vectorDaemonSet: daemonSet.new(name, [
                       container.new(name, 'timberio/vector:0.43.0-debian')
                       + container.withArgs(['--config', '/etc/vector/vector.toml'])
                       + container.withEnv([
                         { name: 'VECTOR_SELF_NODE_NAME', valueFrom: { fieldRef: { fieldPath: 'spec.nodeName' } } },
                         { name: 'VECTOR_SELF_POD_NAME', valueFrom: { fieldRef: { fieldPath: 'metadata.name' } } },
                         { name: 'VECTOR_SELF_POD_NAMESPACE', valueFrom: { fieldRef: { fieldPath: 'metadata.namespace' } } },
                       ])
                       + container.withVolumeMounts([
                         volumeMount.new('config', '/etc/vector') + volumeMount.withReadOnly(true),
                         volumeMount.new('varlog', '/var/log') + volumeMount.withReadOnly(true),
                         volumeMount.new('varlibdockercontainers', '/var/lib/docker/containers') + volumeMount.withReadOnly(true),
                       ])
                       + container.resources.withRequests({ cpu: '100m', memory: '128Mi' })
                       + container.resources.withLimits({ cpu: '500m', memory: '512Mi' }),
                     ])
                     + daemonSet.metadata.withNamespace(vl.namespace)
                     + daemonSet.metadata.withLabels(labels)
                     + daemonSet.spec.selector.withMatchLabels(labels)
                     + daemonSet.spec.template.metadata.withLabels(labels)
                     + daemonSet.spec.template.spec.withServiceAccountName(name)
                     + daemonSet.spec.template.spec.withTolerations([
                       { key: 'node-role.kubernetes.io/control-plane', operator: 'Exists', effect: 'NoSchedule' },
                     ])
                     + daemonSet.spec.template.spec.withVolumes([
                       volume.fromConfigMap('config', name + '-config'),
                       { name: 'varlog', hostPath: { path: '/var/log' } },
                       { name: 'varlibdockercontainers', hostPath: { path: '/var/lib/docker/containers' } },
                     ]),
  },
}
