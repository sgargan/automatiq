local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local pvc = k.core.v1.persistentVolumeClaim;

{
  new(cfg, module):: {
    local config = cfg[module],
    pvc: pvc.new(config.name)
         + pvc.metadata.withNamespace(config.namespace)
         + pvc.spec.withAccessModes(['ReadWriteOnce'])
         + pvc.spec.resources.withRequests({ storage: config.storageSize }),
  },
}
