#!/bin/zsh
# Exporta el juego a HTML5 y lo publica en AWS (S3 + CloudFront).
#
#   herramientas/deploy_web.sh            exporta + sube + invalida la caché
#   herramientas/deploy_web.sh --solo-subir   sube lo que ya hay en build/web
#
# Requisitos: Godot 4.7 con las plantillas de exportación web instaladas,
# AWS CLI con credenciales de la cuenta, brotli (brew install brotli) y el
# preset "Web" de export_presets.cfg.
#
# Los archivos grandes (.wasm, .pck, .js) se suben YA COMPRIMIDOS con brotli y
# la cabecera Content-Encoding: br. CloudFront solo comprime al vuelo hasta
# 10 MB, y el motor pesa ~40 MB: sin esto, la carga tarda 4 veces más.
set -euo pipefail

BUCKET="TU-BUCKET"
DISTRIBUTION_ID="TU-DISTRIBUCION"
URL="https://dsdmppm8t3wom.cloudfront.net"
GODOT="${GODOT:-$HOME/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot}"

PROYECTO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROYECTO"
command -v brotli >/dev/null || { echo "Falta brotli: brew install brotli"; exit 1; }

if [[ "${1:-}" != "--solo-subir" ]]; then
	echo "==> Exportando a build/web ..."
	rm -rf build/web && mkdir -p build/web
	"$GODOT" --headless --path . --export-release "Web" build/web/index.html > /tmp/godot_export.log 2>&1 \
		|| { tail -20 /tmp/godot_export.log; echo "Falló la exportación"; exit 1; }
	ls -la build/web | awk 'NR>3 {print "   ", $5, $9}'
fi

echo "==> Comprimiendo con brotli ..."
rm -rf build/web_br && mkdir -p build/web_br
for f in index.wasm index.pck index.js index.audio.worklet.js index.audio.position.worklet.js; do
	brotli -f -q 11 -o "build/web_br/$f" "build/web/$f"
	printf "    %-34s %9d -> %9d bytes\n" "$f" "$(stat -f%z "build/web/$f")" "$(stat -f%z "build/web_br/$f")"
done

# Tipo MIME de cada archivo comprimido (el navegador exige el .wasm exacto)
tipo() {
	case "$1" in
		*.wasm) echo "application/wasm" ;;
		*.js)   echo "application/javascript" ;;
		*.pck)  echo "application/octet-stream" ;;
	esac
}

echo "==> Subiendo a s3://$BUCKET ..."
# Imágenes e iconos: tal cual, con tipo automático
aws s3 sync build/web "s3://$BUCKET" --delete \
	--exclude "*.wasm" --exclude "*.pck" --exclude "*.js" --exclude "*.html" \
	--cache-control "public, max-age=86400" --only-show-errors
# Comprimidos: mismo nombre, Content-Encoding: br
for f in build/web_br/*; do
	nombre="$(basename "$f")"
	maxage=86400
	[[ "$nombre" == "index.wasm" ]] && maxage=31536000 # el motor solo cambia con la versión de Godot
	aws s3 cp "$f" "s3://$BUCKET/$nombre" --content-type "$(tipo "$nombre")" \
		--content-encoding br --cache-control "public, max-age=$maxage" --only-show-errors
done
aws s3 cp build/web/index.html "s3://$BUCKET/index.html" --content-type "text/html; charset=utf-8" \
	--cache-control "no-cache" --only-show-errors

echo "==> Invalidando la caché de CloudFront ..."
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*" --query 'Invalidation.Id' --output text

echo "==> Listo: $URL"
