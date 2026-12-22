// Envoy Gateway infrastructure: Helm chart install, GatewayClass, EnvoyProxy tuning, and the Gateway listener.
//
// The Helm chart (gateway-helm) deploys the Envoy Gateway controller into envoy-gateway-system.
// The EnvoyProxy sets service type to NodePort and fixes the HTTP NodePort to 30080
// so kind can route traffic via containerPort 30080 → hostPort 8080 (kind-config.yaml).
// HTTPRoutes in the home-automation namespace reference the 'eg' gateway by name.

local tanka = import 'github.com/grafana/jsonnet-libs/tanka-util/main.libsonnet';
local helm = tanka.helm.new(std.thisFile);
local ns = import '../common/namespace.libsonnet';

{
  new(config):: {
    local gateway = config.gateway,
    local namespace = gateway.namespace,

    gwns: ns.new(config, 'gateway'),

    // Deploys the Envoy Gateway controller and CRDs via the vendored Helm chart.
    install: helm.template('eg', './charts/gateway-helm', {
      namespace: namespace,
      values: {
        topologyInjector: {
          enabled: false,
        },
      },
    }),

    gatewayClass: {
      apiVersion: 'gateway.networking.k8s.io/v1',
      kind: 'GatewayClass',
      metadata: { name: 'eg' },
      spec: {
        controllerName: 'gateway.envoyproxy.io/gatewayclass-controller',
        parametersRef: {
          group: 'gateway.envoyproxy.io',
          kind: 'EnvoyProxy',
          name: 'proxy-config',
          namespace: namespace,
        },
      },
    },

    // Patches the envoy proxy service to NodePort with a fixed port so
    // kind's containerPort mapping (30080 → hostPort 8080) is predictable.
    envoyProxy: {
      apiVersion: 'gateway.envoyproxy.io/v1alpha1',
      kind: 'EnvoyProxy',
      metadata: {
        name: 'proxy-config',
        namespace: namespace,
      },
      spec: {
        provider: {
          type: 'Kubernetes',
          kubernetes: {
            envoyService: {
              type: 'NodePort',
              patch: {
                type: 'StrategicMerge',
                value: {
                  spec: {
                    ports: [
                      {
                        name: 'http',
                        port: gateway.port,
                        targetPort: 10000 + gateway.port,
                        nodePort: 30000 + gateway.port,
                      },
                    ],
                  },
                },
              },
            },
          },
        },
      },
    },

    gateway: {
      apiVersion: 'gateway.networking.k8s.io/v1',
      kind: 'Gateway',
      metadata: {
        name: 'eg',
        namespace: namespace,
      },
      spec: {
        gatewayClassName: 'eg',
        listeners: [
          {
            name: 'http',
            protocol: 'HTTP',
            port: 80,
            allowedRoutes: { namespaces: { from: 'All' } },
          },
        ],
      },
    },
  },
}
