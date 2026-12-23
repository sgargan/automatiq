local storage = import '../common/storage.libsonnet';
local deployment = import './deployment.libsonnet';
local workflows = import './workflows.libsonnet';
local services = import '../common/services.libsonnet';
local httproute = import '../common/httproute.libsonnet';
local namespace = import '../common/namespace.libsonnet';

{
  new( config )::
    namespace.new(config, 'n8n')
    + deployment.new(config)
    + workflows.new(config)
    + storage.new(config, 'n8n')
    + services.new(config, 'n8n')
    + httproute.new(config, 'n8n'),
}
