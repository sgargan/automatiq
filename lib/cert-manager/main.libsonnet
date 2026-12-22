local tanka = import 'github.com/grafana/jsonnet-libs/tanka-util/main.libsonnet';
local helm = tanka.helm.new(std.thisFile);
local ns = import '../common/namespace.libsonnet';

{
  new(config):: {
    local cm = config.certManager,
    local gw = config.gateway,
    local namespace = cm.namespace,

    certManagerNamespace: {
      apiVersion: 'v1',
      kind: 'Namespace',
      metadata: { name: namespace },
    },

    install: helm.template('cert-manager', './charts/cert-manager', {
      namespace: namespace,
      values: {
        crds: { enabled: true },
      },
    }),

    // CA key pair for the ClusterIssuer (tls.crt = CA cert, tls.key = CA private key).
    caSecret: {
      apiVersion: 'v1',
      kind: 'Secret',
      metadata: {
        name: cm.caSecretName,
        namespace: namespace,
      },
      type: 'kubernetes.io/tls',
      stringData: {
        'tls.crt': importstr '../../ca.crt',
        'tls.key': importstr '../../tls.key',
      },
    },

    clusterIssuer: {
      apiVersion: 'cert-manager.io/v1',
      kind: 'ClusterIssuer',
      metadata: { name: cm.issuerName },
      spec: {
        ca: { secretName: cm.caSecretName },
      },
    },

    // Wildcard cert for *.local, issued into the ingress namespace so the Gateway can reference it.
    wildcardCert: {
      apiVersion: 'cert-manager.io/v1',
      kind: 'Certificate',
      metadata: {
        name: 'wildcard-local',
        namespace: gw.namespace,
      },
      spec: {
        secretName: gw.certSecretName,
        issuerRef: {
          name: cm.issuerName,
          kind: 'ClusterIssuer',
        },
        dnsNames: ['*.local', "*.home"],
      },
    },
  },
}
