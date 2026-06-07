local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local ns = k.core.v1.namespace;
{
    new(config, module):: {
        namespace: ns.new(config[module].namespace)
    },
}