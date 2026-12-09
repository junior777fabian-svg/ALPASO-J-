#!/usr/bin/env bash
# Buzón local para cuando no se puede descargar mailpit (pasa en la nube del
# agente). Arranca tools/mail-sink.cjs dentro de la red de Supabase con el
# nombre que espera el servicio de cuentas, y lo publica en el puerto 54324,
# igual que mailpit. Primero hay que iniciar el servidor sin mailpit:
#   npx supabase start -x realtime,imgproxy,mailpit,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
set -euo pipefail
cd "$(dirname "$0")/.."
image=$(docker ps --filter name=supabase_storage_alpaso --format '{{.Image}}')
if [ -z "$image" ]; then
  echo "El servidor local no está iniciado." >&2
  exit 1
fi
docker rm -f supabase_inbucket_alpaso >/dev/null 2>&1 || true
docker run -d --name supabase_inbucket_alpaso --network supabase_network_alpaso \
  -p 127.0.0.1:54324:8025 -v "$PWD/tools/mail-sink.cjs:/sink.cjs:ro" \
  --entrypoint node "$image" /sink.cjs 1025 8025 >/dev/null
echo "Buzón local en http://127.0.0.1:54324"
