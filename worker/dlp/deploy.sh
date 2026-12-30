#!/usr/bin/env bash
# Deploy the dlp worker without wrangler.
# Usage:
#   CF_TOKEN=... ACCOUNT_ID=... API_KEY=... TG_TOKEN=... TG_SECRET=... ./deploy.sh
set -euo pipefail
: "${CF_TOKEN:?}"; : "${ACCOUNT_ID:?}"; : "${API_KEY:?}"; : "${TG_TOKEN:?}"; : "${TG_SECRET:?}"
# Durable Object class migration only on the very first deploy:
#   MIGRATION_TAG=v1
if [ -n "${MIGRATION_TAG:-}" ]; then
  MIGRATIONS="  \"migrations\": {\"new_tag\": \"${MIGRATION_TAG}\", \"new_sqlite_classes\": [\"Inbox\"]},"
else
  MIGRATIONS=""
fi
meta=$(mktemp)
cat > "$meta" <<JSON
{
  "main_module": "worker.js",
  "compatibility_date": "2026-12-30",
$MIGRATIONS  "bindings": [
    {"type": "durable_object_namespace", "name": "INBOX", "class_name": "Inbox"},
    {"type": "secret_text", "name": "API_KEY", "text": "${API_KEY}"},
    {"type": "plain_text", "name": "AUTH_POST_IDS", "text": "${AUTH_POST_IDS:-}"},
    {"type": "plain_text", "name": "AUTH_FOLLOW_ACCOUNT", "text": "${AUTH_FOLLOW_ACCOUNT:-amkyaw.dev1}"},
    {"type": "plain_text", "name": "AUTH_POST_ACCOUNT", "text": "${AUTH_POST_ACCOUNT:-amkyaw.dev1}"},
    {"type": "secret_text", "name": "TG_TOKEN", "text": "${TG_TOKEN}"},
    {"type": "secret_text", "name": "TG_SECRET", "text": "${TG_SECRET}"}
  ]
}
JSON
curl -sS -X PUT \
  -H "Authorization: Bearer ${CF_TOKEN}" \
  "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/workers/scripts/dlp" \
  -F "metadata=@${meta};type=application/json" \
  -F "worker.js=@$(dirname "$0")/worker.js;type=application/javascript+module" |
  python3 -c "import json,sys; d=json.load(sys.stdin); print('deploy:', d.get('success'), d.get('errors'))"
rm -f "$meta"
