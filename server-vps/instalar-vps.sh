#!/usr/bin/env bash
# Uso (na VPS, como root):  bash instalar-vps.sh seu-email@exemplo.com
# Configura https://sinosdesk.com.br/version/latest usando o APACHE que já roda na VPS (porta 80).
# NÃO reinicia apache nem docker: só "reload" depois de "apachectl configtest".
# Os outros sites do Apache não são alterados: cria apenas um VirtualHost novo para o domínio.
set -euo pipefail
DOMAIN=sinosdesk.com.br
EMAIL="${1:-}"
[ -n "$EMAIL" ] || { echo "Use assim: $0 seu-email@exemplo.com"; exit 1; }
[ "$(id -u)" = 0 ] || { echo "Rode como root."; exit 1; }
command -v apache2ctl >/dev/null || { echo "apache2 não encontrado."; exit 1; }

echo "== 1. Situação atual =="
ss -ltnp | grep -E ':(80|443)\s' || true
apache2ctl -S 2>&1 | head -20 || true

echo "== 2. Certbot =="
if ! command -v certbot >/dev/null || ! dpkg -s python3-certbot-apache >/dev/null 2>&1; then
  apt-get install -y certbot python3-certbot-apache 2>&1 | grep -v '^W: ' || true
fi
dpkg -s python3-certbot-apache >/dev/null 2>&1 || { echo "Falhou instalar python3-certbot-apache."; exit 1; }

echo "== 3. Firewall (443) =="
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 80/tcp; ufw allow 443/tcp
else
  echo "ufw inativo. Se a 443 continuar fechada, libere no painel da Hostinger (Firewall da VPS)."
fi

echo "== 4. Arquivo de versão e VirtualHost =="
DIR=/var/www/sinosdesk
mkdir -p "$DIR"
[ -f "$DIR/latest.json" ] || echo '{"url":"https://github.com/brunotrevizani1/sinosDesk/releases/tag/v1.5.5"}' > "$DIR/latest.json"
chmod 755 "$DIR"; chmod 644 "$DIR/latest.json"

SITE=/etc/apache2/sites-available/${DOMAIN}.conf
cat > "$SITE" <<EOF
<VirtualHost *:80>
    ServerName ${DOMAIN}
    DocumentRoot ${DIR}
    Alias /version/latest ${DIR}/latest.json
    <Directory ${DIR}>
        Require all granted
    </Directory>
    <Location /version/latest>
        ForceType application/json
        Header set Cache-Control "no-store"
    </Location>
</VirtualHost>
EOF
a2enmod headers >/dev/null
a2ensite "${DOMAIN}" >/dev/null
apache2ctl configtest
systemctl reload apache2

echo "== 5. Certificado HTTPS =="
certbot --apache -d "$DOMAIN" -m "$EMAIL" --agree-tos --no-eff-email --redirect -n
apache2ctl configtest && systemctl reload apache2

echo "== 6. Teste =="
curl -s -X POST "https://${DOMAIN}/version/latest"; echo
echo "Pronto. Para avisar os clientes de uma versão nova: bash publicar-versao.sh vX.Y.Z"
