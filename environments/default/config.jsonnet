{
    n8n: {
        name: 'n8n',
        namespace: 'n8n',
        storageSize: '5Gi',
        port: 5678,
        image: 'n8nio/n8n:latest',
        webhookBaseUrl: 'http://localhost:%d' % self.port,
    },
    ha: {
        name: 'homeassistant',
        namespace: 'home-automation',
        storageSize: '5Gi',
        port: 8123,
        image: 'ghcr.io/home-assistant/home-assistant:stable',
    },
    gateway: {
        namespace: 'ingress',
        port: 80,
        tlsPort: 443,
        certSecretName: 'wildcard-local-tls',
    },
    vm: {
        name: 'victoriametrics',
        namespace: 'o11y',
        appNamespace: 'home-automation',
        storageSize: '5Gi',
        port: 8428,
        image: 'victoriametrics/victoria-metrics:latest',
    },
    vl: {
        name: 'victorialogs',
        namespace: 'o11y',
        storageSize: '5Gi',
        port: 9428,
        image: 'victoriametrics/victoria-logs:latest',
    },
    grafana: {
        name: 'grafana',
        namespace: 'o11y',
        port: 3000,
        image: 'grafana/grafana:latest',
    },
    certManager: {
        namespace: 'cert-manager',
        issuerName: 'ca-issuer',
        caSecretName: 'ca-key-pair',
    },
    serviceFqdn(module):: '%s.%s.svc.cluster.local' % [module.name, module.namespace],
    serviceUrl(module):: '%s:%d' % [self.serviceFqdn(module), module.port],
}

