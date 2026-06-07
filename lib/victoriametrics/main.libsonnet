local storage = import '../common/storage.libsonnet';
local namespace = import '../common/namespace.libsonnet';
local vmConfig = import './config.libsonnet';
local deployment = import './deployment.libsonnet';
local services = import '../common/services.libsonnet';
local httproute = import '../common/httproute.libsonnet';

{
  new(config)::
    namespace.new(config, 'vm')
    + storage.new(config, 'vm')
    + vmConfig.new(config)
    + deployment.new(config)
    + services.new(config, 'vm')
    + httproute.new(config, 'vm'),
}
