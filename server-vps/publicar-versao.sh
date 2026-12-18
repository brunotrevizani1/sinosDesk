#!/usr/bin/env bash
# Uso (na VPS, como root): bash publicar-versao.sh v1.5.6
# Faz todos os clientes abertos passarem a receber o aviso de atualização para essa versão.
# Rode SÓ depois que o workflow do GitHub terminou e a Release v1.5.6 existe.
set -euo pipefail
TAG="${1:-}"
[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Use assim: $0 v1.5.6"; exit 1; }
URL="https://github.com/brunotrevizani1/sinosDesk/releases/tag/${TAG}"
# confere se a Release existe antes de avisar os clientes
code=$(curl -s -o /dev/null -w '%{http_code}' "https://github.com/brunotrevizani1/sinosDesk/releases/download/${TAG}/sinosdesk-update.json.sig" -L)
[ "$code" = "200" ] || { echo "A Release ${TAG} ainda não tem os arquivos de atualização (HTTP $code). Abortei."; exit 1; }
if [ -d /var/www/sinosdesk ]; then   # Apache (instalar-vps.sh): arquivo estático, sem reload
  echo "{\"url\":\"${URL}\"}" > /var/www/sinosdesk/latest.json
else                                  # Nginx
  echo "return 200 '{\"url\":\"${URL}\"}';" > /etc/nginx/sinosdesk-version.conf
  nginx -t && systemctl reload nginx
fi
echo "Pronto: clientes serão avisados da ${TAG}."
curl -s -X POST https://sinosdesk.com.br/version/latest; echo
