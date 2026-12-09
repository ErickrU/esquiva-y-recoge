#!/bin/zsh
# Exporta el juego a HTML5 y lo publica en AWS (S3 + CloudFront).
#
#   herramientas/deploy_web.sh --crear-infra  crea (o actualiza) el bucket y la distribución
#   herramientas/deploy_web.sh                exporta + sube + invalida la caché
#   herramientas/deploy_web.sh --solo-subir   sube lo que ya hay en build/web
#
# Requisitos: Godot 4.7 con las plantillas de exportación web instaladas,
# AWS CLI v2 con credenciales de TU cuenta, brotli (brew install brotli) y el
# preset "Web" de export_presets.cfg. Guía completa: docs/DESPLIEGUE.md.
#
# A dónde se sube. Por orden:
#   1. Variables de entorno BUCKET, DISTRIBUTION_ID y URL.
#   2. El archivo herramientas/deploy.local.env (no se versiona) con esas variables.
#   3. Las salidas de la pila de CloudFormation $PILA (por defecto
#      esquiva-y-recoge-web), creada con --crear-infra a partir de herramientas/web.yaml.
# En el repositorio no hay ningún identificador de cuenta, bucket ni distribución.
#
# Los archivos grandes (.wasm, .pck, .js) se suben YA COMPRIMIDOS con brotli y
# la cabecera Content-Encoding: br. CloudFront solo comprime al vuelo hasta
# 10 MB, y el motor pesa ~40 MB: sin esto, la carga tarda 4 veces más.
set -euo pipefail
PROYECTO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROYECTO"
PILA="${PILA:-esquiva-y-recoge-web}"

if [[ "${1:-}" == "--crear-infra" ]]; then
	echo "==> Desplegando la pila $PILA (bucket privado + CloudFront; tarda unos 5 minutos) ..."
	aws cloudformation deploy --stack-name "$PILA" --template-file herramientas/web.yaml --no-fail-on-empty-changeset
	aws cloudformation describe-stacks --stack-name "$PILA" --query 'Stacks[0].Outputs[].[OutputKey,OutputValue]' --output text
	echo "==> Listo. Ahora publica el juego con: herramientas/deploy_web.sh"
	exit 0
fi

# Godot: $GODOT, o «godot» en el PATH, o las instalaciones habituales de macOS
if [[ -z "${GODOT:-}" ]]; then
	for candidato in "$(command -v godot 2>/dev/null || true)" \
		"$HOME/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot" \
		"/Applications/Godot.app/Contents/MacOS/Godot"; do
		[[ -n "$candidato" && -x "$candidato" ]] && { GODOT="$candidato"; break; }
	done
fi

# Destino: entorno > deploy.local.env > salidas de la pila
[[ -f herramientas/deploy.local.env ]] && source herramientas/deploy.local.env
salida_pila() {
	aws cloudformation describe-stacks --stack-name "$PILA" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text 2>/dev/null || true
}
BUCKET="${BUCKET:-$(salida_pila Bucket)}"
DISTRIBUTION_ID="${DISTRIBUTION_ID:-$(salida_pila DistribucionId)}"
URL="${URL:-$(salida_pila Url)}"
if [[ -z "$BUCKET" || -z "$DISTRIBUTION_ID" || "$BUCKET" == "None" ]]; then
	echo "No sé a dónde subir: no hay BUCKET / DISTRIBUTION_ID ni existe la pila «$PILA»."
	echo "Crea la infraestructura con: herramientas/deploy_web.sh --crear-infra   (ver docs/DESPLIEGUE.md)"
	exit 1
fi
command -v brotli >/dev/null || { echo "Falta brotli: brew install brotli"; exit 1; }

if [[ "${1:-}" != "--solo-subir" ]]; then
	echo "==> Exportando a build/web ..."
	rm -rf build/web && mkdir -p build/web
	[[ -n "${GODOT:-}" ]] || { echo "No encuentro Godot: pon GODOT=/ruta/al/ejecutable"; exit 1; }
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
