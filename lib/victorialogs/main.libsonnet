local storage = import '../common/storage.libsonnet';
local deployment = import './deployment.libsonnet';
local services = import '../common/services.libsonnet';
local httproute = import '../common/httproute.libsonnet';
local vector = import './vector.libsonnet';

{
  new(config)::
    storage.new(config, 'vl')
    + deployment.new(config)
    + services.new(config, 'vl')
    + httproute.new(config, 'vl')
    + vector.new(config),
}
