# home-automation cluster

A local [kind](https://kind.sigs.k8s.io/) cluster running Home Assistant, n8n, VictoriaMetrics, VictoriaLogs, and Grafana behind an Envoy Gateway ingress.

## Prerequisites

```bash
task deps:install:macos   # installs kind, kubectl, tanka, jsonnet-bundler
```

## Bootstrap

```bash
task bootstrap            # creates cluster, vendors deps, applies stack
task fix-ownership        # run once after bootstrap to transfer SSA field ownership to Tanka
```

On subsequent changes:

```bash
task apply
```

## Endpoints

All services are routed via Envoy Gateway on `localhost:8080`. Add entries to `/etc/hosts`:

```
127.0.0.1  homeassistant.local n8n.local grafana.local victoriametrics.local victorialogs.local
```

| Service           | URL                                   |
|-------------------|---------------------------------------|
| Home Assistant    | http://homeassistant.local:8080       |
| n8n               | http://n8n.local:8080                 |
| Grafana           | http://grafana.local:8080             |
| VictoriaMetrics   | http://victoriametrics.local:8080     |
| VictoriaLogs      | http://victorialogs.local:8080        |

```bash
curl http://homeassistant.local:8080
curl http://n8n.local:8080
curl http://grafana.local:8080
curl http://victoriametrics.local:8080/metrics
curl http://victorialogs.local:8080/select/logsql/query?query='*'
```

## Post-bootstrap configuration

After Home Assistant's first run, generate a long-lived token and update the secret so VictoriaMetrics can scrape it:

```bash
task vm:set-token TOKEN=<ha-token>
task apply
```

## Tear down

```bash
task cluster:delete
```
