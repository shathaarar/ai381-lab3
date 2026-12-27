#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

# Reuse the cached Lab 5 Python image to run the provided lightweight gateway.
gateway_image=$(kubectl -n churn get deployment churn-api -o jsonpath='{.spec.template.spec.containers[0].image}')
kubectl -n monitoring create configmap lab6-gateway-code \
  --from-file=gateway.py=llm/gateway.py --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: lab6-gateway
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels: {app: lab6-gateway}
  template:
    metadata:
      labels: {app: lab6-gateway}
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
        seccompProfile: {type: RuntimeDefault}
      containers:
        - name: gateway
          image: ${gateway_image}
          imagePullPolicy: IfNotPresent
          command: [python, -u, /gateway/gateway.py]
          env:
            - name: LLM_UPSTREAM
              value: http://ollama.llm-serving.svc.cluster.local:11434
            - name: PYTHONDONTWRITEBYTECODE
              value: "1"
          ports:
            - {name: http, containerPort: 8001}
          resources:
            requests: {cpu: 20m, memory: 32Mi}
            limits: {cpu: 200m, memory: 128Mi}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities: {drop: [ALL]}
          readinessProbe:
            httpGet: {path: /health, port: http}
          volumeMounts:
            - {name: code, mountPath: /gateway, readOnly: true}
      volumes:
        - name: code
          configMap: {name: lab6-gateway-code}
---
apiVersion: v1
kind: Service
metadata:
  name: lab6-gateway
  namespace: monitoring
  labels: {app: lab6-gateway}
spec:
  selector: {app: lab6-gateway}
  ports:
    - {name: http, port: 8001, targetPort: http}
---
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: lab6-gateway
  namespace: monitoring
  labels: {release: monitoring}
spec:
  selector:
    matchLabels: {app: lab6-gateway}
  endpoints:
    - {port: http, path: /metrics, interval: 15s}
EOF

kubectl apply -f monitoring/llm-dashboard.yaml
kubectl -n monitoring rollout status deployment/lab6-gateway --timeout=120s

# Use separate local ports to avoid interfering with existing port-forwards.
kubectl -n monitoring port-forward svc/lab6-gateway 18001:8001 > /tmp/lab6-gateway-forward.log 2>&1 &
gateway_forward_pid=$!
for attempt in {1..20}; do
  if curl -fsS --max-time 2 http://127.0.0.1:18001/health >/dev/null 2>&1; then break; fi
  if ! kill -0 "$gateway_forward_pid" 2>/dev/null; then
    cat /tmp/lab6-gateway-forward.log
    exit 1
  fi
  sleep 1
done
curl -fsS --max-time 5 http://127.0.0.1:18001/health

for request_number in {1..6}; do
  printf '\nRequest %s of 6\n' "$request_number"
  curl -fsS --max-time 180 http://127.0.0.1:18001/v1/chat/completions \
    -H 'Content-Type: application/json' \
    -d '{"model":"qwen2.5:1.5b","messages":[{"role":"user","content":"Say hello briefly."}],"max_tokens":12,"stream":false,"temperature":0}'
  printf '\n'
  sleep 15
done

curl -fsS --max-time 10 http://127.0.0.1:18001/metrics
kubectl -n monitoring port-forward svc/monitoring-grafana 3001:80 > /tmp/lab6-grafana-forward.log 2>&1 &
printf '\nOpen http://localhost:3001 and select AI381 Lab 6 LLM Operations.\n'
printf 'Keep this terminal open while viewing the dashboard.\n'
