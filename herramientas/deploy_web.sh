#!/bin/zsh
# Exporta el juego a HTML5 y lo publica en AWS (S3 + CloudFront).
#
#   herramientas/deploy_web.sh            exporta + sube + invalida la caché
#   herramientas/deploy_web.sh --solo-subir   sube lo que ya hay en build/web
#
# Requisitos: Godot 4.7 con las plantillas de exportación web instaladas,
# AWS CLI con credenciales de la cuenta, y el preset "Web" de export_presets.cfg.
set -euo pipefail

BUCKET="TU-BUCKET"
DISTRIBUTION_ID="TU-DISTRIBUCION"
URL="https://dsdmppm8t3wom.cloudfront.net"
GODOT="${GODOT:-$HOME/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot}"

PROYECTO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROYECTO"

if [[ "${1:-}" != "--solo-subir" ]]; then
	echo "==> Exportando a build/web ..."
	rm -rf build/web && mkdir -p build/web
	"$GODOT" --headless --path . --export-release "Web" build/web/index.html > /tmp/godot_export.log 2>&1 \
		|| { tail -20 /tmp/godot_export.log; echo "Falló la exportación"; exit 1; }
	ls -la build/web | awk 'NR>3 {print "   ", $5, $9}'
fi

echo "==> Subiendo a s3://$BUCKET ..."
# El resto de archivos con su tipo MIME automático; los que el navegador
# exige exactos van aparte.
aws s3 sync build/web "s3://$BUCKET" --delete \
	--exclude "*.wasm" --exclude "*.pck" --exclude "*.js" --exclude "*.html" \
	--cache-control "public, max-age=86400"
aws s3 cp build/web/index.wasm "s3://$BUCKET/index.wasm" --content-type "application/wasm" --cache-control "public, max-age=31536000"
aws s3 cp build/web/index.pck  "s3://$BUCKET/index.pck"  --content-type "application/octet-stream" --cache-control "public, max-age=86400"
for js in build/web/*.js; do
	aws s3 cp "$js" "s3://$BUCKET/$(basename "$js")" --content-type "application/javascript" --cache-control "public, max-age=86400"
done
aws s3 cp build/web/index.html "s3://$BUCKET/index.html" --content-type "text/html; charset=utf-8" --cache-control "no-cache"

echo "==> Invalidando la caché de CloudFront ..."
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*" --query 'Invalidation.Id' --output text

echo "==> Listo: $URL"
