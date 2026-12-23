local plugins = [
  'victoriametrics-metrics-datasource',
  'victoriametrics-logs-datasource',
];

{
  plugins:: plugins,

  installEnv:: {
    name: 'GF_INSTALL_PLUGINS',
    value: std.join(',', plugins),
  },
}
