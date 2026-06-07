local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';

local service = k.core.v1.service;
local servicePort = k.core.v1.servicePort;

{
  new(cfg, module):: {
    local config = cfg[module],
    local name = config.name,
    local labels = { 'app.kubernetes.io/name': name },

    service: service.new(name, labels, [
               servicePort.new(config.port, config.port) 
               + servicePort.withName('http'),
             ])
             + service.metadata.withNamespace(config.namespace),
  },
}
