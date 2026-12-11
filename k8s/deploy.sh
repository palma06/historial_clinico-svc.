#!/usr/bin/env bash
set -euo pipefail

image=$1
coverage=$2
namespace=ep3
mkdir -p evidence
kubectl create namespace "$namespace" --dry-run=client -o yaml | kubectl apply -f -
k=(kubectl -n "$namespace")

apply_config() {
  "${k[@]}" create configmap "$1" --from-file="$2" --dry-run=client -o yaml | "${k[@]}" apply -f -
}

start=$SECONDS
"${k[@]}" apply -f monitoring/rbac.yaml
apply_config prometheus-config monitoring/prometheus.yml
apply_config loki-config monitoring/loki.yml
apply_config alloy-config monitoring/config.alloy
apply_config grafana-sources monitoring/datasources.yml
apply_config grafana-provision monitoring/dashboards.yml
apply_config grafana-dashboards monitoring/ev3.json

if ! "${k[@]}" get secret grafana-admin >/dev/null 2>&1; then
  openssl rand -hex 24 | tr -d '\n' |
    "${k[@]}" create secret generic grafana-admin --from-file=password=/dev/stdin
fi

"${k[@]}" apply -f monitoring/stack.yaml
revision=$(sha256sum monitoring/{prometheus.yml,loki.yml,config.alloy,datasources.yml,dashboards.yml,ev3.json} | sha256sum | cut -d' ' -f1)
for component in prometheus loki alloy grafana; do
  "${k[@]}" patch deployment "$component" --type merge -p \
    "{\"spec\":{\"template\":{\"metadata\":{\"annotations\":{\"ep3/monitoring-config\":\"$revision\"}}}}}"
done

"${k[@]}" apply -f k8s/istio.yaml
sed "s|APP_IMAGE_REPLACE|$image|" k8s/app.yaml | "${k[@]}" apply -f -
"${k[@]}" annotate deployment historial-clinico \
  "ep3/commit=$GITHUB_SHA" "ep3/run=$GITHUB_RUN_ID" --overwrite

forward() {
  "${k[@]}" port-forward "svc/$1" "$2:$3" >"evidence/forward-$1.log" 2>&1 &
  pids+=("$!")
}
pids=()
trap 'for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done' EXIT

for component in historial-clinico pushgateway prometheus loki alloy grafana; do
  "${k[@]}" rollout status "deployment/$component" --timeout=240s
done

"${k[@]}" get pods -l app=historial-clinico -o json > evidence/mesh.json
jq -e 'any(.items[] | (.status.containerStatuses[]?, .status.initContainerStatuses[]?); .name == "istio-proxy" and .ready)' evidence/mesh.json
forward historial-clinico 18080 8080
forward pushgateway 19091 9091
forward prometheus 19090 9090
forward loki 13100 3100
forward grafana 13000 3000

for url in \
  http://localhost:18080/api/expedientes \
  http://localhost:19091/-/ready \
  http://localhost:19090/-/ready \
  http://localhost:13100/ready \
  http://localhost:13000/api/health; do
  curl --fail --silent --show-error --retry 30 --retry-all-errors --retry-delay 2 --max-time 5 "$url" >/dev/null
done

duration=$((SECONDS - start))
printf '# TYPE ep3_coverage_percent gauge\nep3_coverage_percent %s\n# TYPE ep3_deploy_seconds gauge\nep3_deploy_seconds %s\n' "$coverage" "$duration" |
  curl --fail --silent --show-error --request PUT --data-binary @- \
    http://localhost:19091/metrics/job/ep3_pipeline

printf 'commit=%s\nimage=%s\nrun=%s\ncoverage_percent=%s\ndeploy_seconds=%s\n' \
  "$GITHUB_SHA" "$image" "$GITHUB_RUN_ID" "$coverage" "$duration" > evidence/deployment.txt

curl --fail --silent --show-error http://localhost:18080/api/expedientes | jq -e 'type == "array"'
"${k[@]}" get deployment,pod,service -o wide > evidence/kubernetes.txt
"${k[@]}" get pods -l app=historial-clinico -o jsonpath='{.items[0].status.containerStatuses[0].imageID}'  | sed 's/^/runtime_image_id=/' >> evidence/deployment.txt
printf '\n' >> evidence/deployment.txt

metric() {
  local name=$1 query=$2
  for attempt in {1..20}; do
    curl --fail --silent --show-error --get http://localhost:19090/api/v1/query \
      --data-urlencode "query=$query" > "evidence/$name.json"
    if jq -e '.status == "success" and (.data.result | length > 0)' "evidence/$name.json" >/dev/null; then
      return 0
    fi
    sleep 5
  done
  echo "Sin datos en Prometheus para $name" >&2
  return 1
}
metric availability 'up{job="historial-clinico"} == 1'
metric istio_requests 'sum(istio_requests_total{reporter="destination",destination_workload="historial-clinico"}) > 0'
metric traffic 'sum(http_server_requests_seconds_count{uri="/api/expedientes"}) > 0'
metric cpu 'container_cpu_usage_seconds_total{namespace="ep3",container="app"}'
metric memory 'container_memory_working_set_bytes{namespace="ep3",container="app"}'
metric errors 'sum(rate(http_server_requests_seconds_count{uri=~"/api/expedientes.*",status=~"5.."}[2m])) or (0 * max(up{job="historial-clinico"} == 1))'
metric coverage 'ep3_coverage_percent'
metric deployment-duration 'ep3_deploy_seconds'

for attempt in {1..20}; do
  curl --fail --silent --show-error --get http://localhost:13100/loki/api/v1/query_range \
    --data-urlencode 'query={namespace="ep3",app="historial-clinico"} |= "http_request route=/api/expedientes"' \
    > evidence/logs.json
  if jq -e '.status == "success" and (.data.result | length > 0)' evidence/logs.json >/dev/null; then
    exit 0
  fi
  sleep 5
done
echo "Loki no recibió registros de la API" >&2
exit 1
