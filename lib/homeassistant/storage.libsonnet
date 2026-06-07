local k = import 'github.com/jsonnet-libs/k8s-libsonnet/1.35/main.libsonnet';
local pvc = k.core.v1.persistentVolumeClaim;

{
  new(config):: {
    local ha = config.ha,
    pvc: pvc.new('homeassistant')
         + pvc.metadata.withNamespace(ha.namespace)
         + pvc.spec.withAccessModes(['ReadWriteOnce'])
         + pvc.spec.resources.withRequests({ storage: ha.storageSize }),
  },
}
