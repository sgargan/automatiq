// Home automation stack — n8n + Home Assistant on kind
local n8n = import '../../lib/n8n/main.libsonnet';
local ha = import '../../lib/homeassistant/main.libsonnet';
local gateway = import '../../lib/envoy-gateway/main.libsonnet';
local vm = import '../../lib/victoriametrics/main.libsonnet';
local vl = import '../../lib/victorialogs/main.libsonnet';
local grafana = import '../../lib/grafana/main.libsonnet';
local certManager = import '../../lib/cert-manager/main.libsonnet';
local config = import './config.jsonnet';

{
  certManager: certManager.new(config),
  n8s: n8n.new(config),
  ha: ha.new(config),
  gateway: gateway.new(config) + {
    install+: { 'mutating_webhook_configuration_envoy_gateway_topology_injector.ingress':: null },
  },
  vm: vm.new(config),
  vl: vl.new(config),
  grafana: grafana.new(config),
}