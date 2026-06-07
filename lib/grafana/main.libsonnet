local deployment = import './deployment.libsonnet';
local datasources = import './datasources.libsonnet';
local services = import '../common/services.libsonnet';
local httproute = import '../common/httproute.libsonnet';

{
  new(config)::
    datasources.new(config)
    + deployment.new(config)
    + services.new(config, 'grafana')
    + httproute.new(config, 'grafana'),
}
