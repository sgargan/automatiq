local storage = import '../common/storage.libsonnet';
local haConfig = import './config.libsonnet';
local deployment = import './deployment.libsonnet';
local services = import '../common/services.libsonnet';
local httproute = import '../common/httproute.libsonnet';
local namespace = import '../common/namespace.libsonnet';

{
  new(config)::
    namespace.new(config, 'ha')
    + deployment.new(config)
    + haConfig.new(config)
    + storage.new(config, 'ha')
    + services.new(config, 'ha')
    + httproute.new(config, 'ha'),
}
