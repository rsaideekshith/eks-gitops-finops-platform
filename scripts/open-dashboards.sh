cat << 'EOF' > scripts/open-dashboards.sh
#!/usr/bin/env bash
set -euo pipefail

echo "=================================================="
echo "Fetching Argo CD & Grafana Admin Passwords..."
echo "=================================================="

ARGOCD_PASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
GRAFANA_PASS=$(kubectl -n monitoring get secret kube-prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 -d)

echo "1. Argo CD  -> https://localhost:8080  | User: admin | Pass: ${ARGOCD_PASS}"
echo "2. Grafana  -> http://localhost:3000   | User: admin | Pass: ${GRAFANA_PASS}"
echo "3. OpenCost -> http://localhost:9090   | (No login required)"
echo "=================================================="

# Start port-forwards in the background
kubectl port-forward svc/argocd-server -n argocd 8080:443 >/dev/null 2>&1 &
PID1=$!
kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80 >/dev/null 2>&1 &
PID2=$!
kubectl port-forward svc/opencost -n opencost 9090:9090 >/dev/null 2>&1 &
PID3=$!

# Clean up background port-forwards automatically when you press Ctrl+C
trap "echo 'Stopping port-forwards...'; kill $PID1 $PID2 $PID3 2>/dev/null || true" EXIT

sleep 3

# Auto-open tabs in default browser (works on Windows Git Bash, Linux, and macOS)
if command -v start >/dev/null 2>&1; then
  start https://localhost:8080
  start http://localhost:3000
  start http://localhost:9090
elif command -v xdg-open >/dev/null 2>&1; then
  xdg-open https://localhost:8080
  xdg-open http://localhost:3000
  xdg-open http://localhost:9090
elif command -v open >/dev/null 2>&1; then
  open https://localhost:8080
  open http://localhost:3000
  open http://localhost:9090
fi

echo "Dashboards are live! Press Ctrl+C when you are done viewing."
wait
EOF
chmod +x scripts/open-dashboards.sh
