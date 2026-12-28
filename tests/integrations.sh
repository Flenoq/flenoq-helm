#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
helm lint charts/flenoq
helm lint charts/flenoq -f tests/integrations.yaml
helm template demo charts/flenoq > "$tmp/default.yaml"
helm template demo charts/flenoq -f tests/integrations.yaml > "$tmp/enabled.yaml"
! grep -q 'FLENOQ_S3_\|FLENOQ_SYSTEM_SMTP_\|FLENOQ_SMTP_BRIDGE_\|name: demo-smtp-bridge' "$tmp/default.yaml"
grep -q 'secretKeyRef: {name: "s3-credentials", key: "access-key"}' "$tmp/enabled.yaml"
grep -q 'secretKeyRef: {name: "smtp-credentials", key: "password"}' "$tmp/enabled.yaml"
test "$(grep -c 'name: FLENOQ_SYSTEM_MAIL_TEMPLATES_FILE' "$tmp/enabled.yaml")" = 2
test "$(grep -c 'name: system-mail-templates' "$tmp/enabled.yaml")" = 4
grep -q 'secretName: "bridge-tls"' "$tmp/enabled.yaml"
grep -q 'type: ClusterIP' "$tmp/enabled.yaml"
grep -q 'app: trusted-mail-client' "$tmp/enabled.yaml"
helm template demo charts/flenoq --set smtpBridge.enabled=true,smtpBridge.tlsSecret=bridge-tls > "$tmp/denied.yaml"
grep -q 'ingress: \[\]' "$tmp/denied.yaml"
if helm template demo charts/flenoq --set assetsS3.enabled=true,assetsS3.endpoint=http://s3.example,assetsS3.bucket=b,assetsS3.credentialsSecret=s >/dev/null 2>&1; then
  echo "Insecure S3 endpoint accepted without opt-in" >&2; exit 1
fi
if helm template demo charts/flenoq --set smtpBridge.enabled=true >/dev/null 2>&1; then
  echo "Bridge without TLS secret accepted" >&2; exit 1
fi
if helm template demo charts/flenoq --set systemMail.enabled=true,systemMail.host=smtp,systemMail.from=system@example.com,systemMail.tls=none >/dev/null 2>&1; then
  echo "Unencrypted system SMTP accepted" >&2; exit 1
fi
echo "Helm integration checks passed"
