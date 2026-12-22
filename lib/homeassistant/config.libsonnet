local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local configMap = k.core.v1.configMap;

{
  new(config):: {
    local namespace = config.ha.namespace,
    
    // Minimal configuration.yaml — HA expands it on first run.
    // trusted_proxies covers the envoy-gateway pod CIDR so the API accepts proxied requests.
    configMap: configMap.new('homeassistant-config', {
          'configuration.yaml': |||
            homeassistant:
              name: Home
              latitude: 53.3498
              longitude: -6.2603
              elevation: 10
              unit_system: metric
              time_zone: Europe/Dublin

            http:
              use_x_forwarded_for: true
              trusted_proxies:
                - 10.0.0.0/8
                - 172.16.0.0/12
                - 192.168.0.0/16

            # Enable the webhook integration so n8n can POST to /api/webhook/<id>
            webhook:

            frontend:

            # REST API — needed for n8n HTTP Request nodes targeting HA
            api:

            # Expose metrics at /api/prometheus for VictoriaMetrics to scrape.
            # Requires a long-lived access token — see lib/victoriametrics/config.libsonnet.
            prometheus:
              requires_auth: false

            logger:
              default: warning
          |||,
        })
        + configMap.metadata.withNamespace(namespace),
  },
}
