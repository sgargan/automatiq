{
  new(cfg, module):: {
    local config = cfg[module],

    httpRoute: {
      apiVersion: 'gateway.networking.k8s.io/v1',
      kind: 'HTTPRoute',
      metadata: {
        name: config.name,
        namespace: config.namespace,
      },
      spec: {
        parentRefs: [{ name: 'eg', namespace: cfg.gateway.namespace }],
        hostnames: [
          '%(name)s.local' % config,
          '%(name)s.home' % config,
          cfg.serviceFqdn(config),
        ],
        rules: [{
          backendRefs: [{ name: config.name, port: config.port }],
        }],
      },
    },
  },
}
