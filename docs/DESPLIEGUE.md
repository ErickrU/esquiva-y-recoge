# Despliegue web en AWS

El juego se exporta a HTML5 con Godot y se sirve como sitio estático:

```
navegador ──HTTPS──> CloudFront (CDN, caché, compresión) ──OAC──> S3 (bucket privado)
```

| Recurso | Valor |
|---|---|
| URL pública | https://dsdmppm8t3wom.cloudfront.net |
| Cuenta / región | TU-CUENTA / us-east-1 |
| Bucket S3 (privado) | `TU-BUCKET` |
| Distribución CloudFront | `TU-DISTRIBUCION` |
| Origin Access Control | `TU-OAC` |

El bucket tiene bloqueado todo acceso público; solo la distribución puede leerlo
(política del bucket con condición `AWS:SourceArn`). Acceder al bucket directo
devuelve 403.

## Publicar una versión nueva

```sh
herramientas/deploy_web.sh              # exporta + sube + invalida caché
herramientas/deploy_web.sh --solo-subir # si ya exportaste desde el editor
```

Requisitos en la máquina: Godot 4.7 con las **plantillas de exportación web**
instaladas (Editor → Gestionar plantillas de exportación), AWS CLI con
credenciales de la cuenta, y el preset `Web` de `export_presets.cfg` (ya está en
el repo). La invalidación tarda 1-3 minutos en propagarse.

## Detalles que importan

- **Content-Type del `.wasm`.** Debe ser `application/wasm`; si no, el navegador
  rechaza compilar el motor. El script lo fuerza al subir.
- **Sin hilos.** El preset exporta con `variant/thread_support=false`, así no
  hacen falta las cabeceras `Cross-Origin-Opener-Policy` /
  `Cross-Origin-Embedder-Policy`. Si algún día activas los hilos, agrega una
  *Response Headers Policy* en CloudFront con esas dos cabeceras.
- **Renderer.** Godot usa automáticamente *Compatibility* (WebGL 2) en web aunque
  el proyecto esté en Forward+.
- **Compresión (lo que más pesa).** CloudFront solo comprime al vuelo archivos
  de hasta 10 MB y el motor (`index.wasm`) pesa ~40 MB, así que sin hacer nada
  viaja sin comprimir (~45 s de descarga). El script lo sube ya comprimido con
  brotli (`-q 11`, 40 MB → 7 MB) y la cabecera `Content-Encoding: br`; el
  navegador lo descomprime solo. Igual con el `.pck` y los `.js`.
- **Caché.** `index.html` se sirve con `no-cache`; el `.wasm` con un año (cambia
  de contenido solo al cambiar de versión de Godot).
- **Peso del `.pck`.** El fondo (`thumb-1920-1351306.png`, 1920×1076) se importa
  con `compress/mode=1` (VRAM, con pérdida) en su `.import`: pasa de 2.7 MB a
  0.4 MB sin diferencia visible. Si agregas imágenes grandes, haz lo mismo.
- **Fuente.** La fuente por defecto del build web no trae los glifos `← →`, por
  eso los textos de controles dicen "Flechas".
- **Costo.** CloudFront tiene 1 TB/mes de salida en la capa gratuita permanente
  y S3 cobra centavos por los 41 MB guardados. Para un proyecto de clase es
  prácticamente 0.

## Cómo se creó (por si hay que rehacerlo)

```sh
aws s3api create-bucket --bucket TU-BUCKET --region us-east-1
aws s3api put-public-access-block --bucket TU-BUCKET \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws cloudfront create-origin-access-control --origin-access-control-config \
  Name=esquiva-y-recoge-oac,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3
aws cloudfront create-distribution --distribution-config file://cf_config.json   # origen S3 + OAC, index.html raíz, redirect-to-https, compresión
aws s3api put-bucket-policy --bucket TU-BUCKET --policy file://bucket_policy.json  # permite s3:GetObject a cloudfront.amazonaws.com con SourceArn = la distribución
```

## Borrar todo

```sh
aws s3 rm s3://TU-BUCKET --recursive
aws s3api delete-bucket --bucket TU-BUCKET
# La distribución primero se deshabilita (update-distribution Enabled=false), se espera a Deployed y luego delete-distribution
aws cloudfront delete-origin-access-control --id TU-OAC --if-match <ETag>
```
