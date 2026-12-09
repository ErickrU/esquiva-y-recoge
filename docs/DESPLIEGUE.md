# Despliegue web en AWS

El juego se exporta a HTML5 con Godot y se sirve como sitio estático:

```
navegador ──HTTPS──> CloudFront (CDN, caché, compresión) ──OAC──> S3 (bucket privado)
```

Todo se crea en **tu propia cuenta de AWS** con la plantilla
[`herramientas/web.yaml`](../herramientas/web.yaml). En el repositorio no hay
identificadores de ninguna cuenta: el script los lee de la pila que tú creas.

El bucket tiene bloqueado todo acceso público; solo la distribución puede leerlo
(política del bucket con condición `AWS:SourceArn`). Acceder al bucket directo
devuelve 403.

## Requisitos

- [Godot 4.7](https://godotengine.org/download) con las **plantillas de
  exportación web** instaladas (Editor → Gestionar plantillas de exportación).
  El script busca Godot en la variable `GODOT`, en el `PATH` (`godot`) y en las
  rutas habituales de macOS.
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
  con credenciales de tu cuenta (`aws configure` o `aws login`) y una región
  elegida (`aws configure set region us-east-1`, por ejemplo).
- `brotli` (`brew install brotli` en macOS, `apt install brotli` en Linux).
- `zsh` (viene con macOS). El script usa `stat -f`, propio de macOS; en Linux hay
  que cambiarlo por `stat -c%s`.

## Primera vez: crear la infraestructura

```sh
herramientas/deploy_web.sh --crear-infra
```

Despliega la pila de CloudFormation `esquiva-y-recoge-web` (unos 5 minutos, casi
todo es CloudFront propagándose) y muestra tres salidas: el bucket, el id de la
distribución y la URL pública (`https://xxxxxxxx.cloudfront.net`). Para usar
otro nombre de pila: `PILA=mi-juego herramientas/deploy_web.sh --crear-infra`.

## Publicar una versión

```sh
herramientas/deploy_web.sh              # exporta + sube + invalida la caché
herramientas/deploy_web.sh --solo-subir # si ya exportaste desde el editor a build/web
```

El script toma el destino, por este orden, de:

1. las variables de entorno `BUCKET`, `DISTRIBUTION_ID` y `URL`;
2. el archivo `herramientas/deploy.local.env` (está en `.gitignore`), útil si
   creaste el bucket y la distribución a mano:

   ```sh
   BUCKET="mi-bucket"
   DISTRIBUTION_ID="EXXXXXXXXXXXXX"
   URL="https://xxxxxxxx.cloudfront.net"
   ```
3. las salidas de la pila `$PILA`.

La invalidación tarda 1-3 minutos en propagarse.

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
  de contenido solo al cambiar de versión de Godot). La distribución usa la
  política administrada *CachingOptimized*, que respeta esas cabeceras.
- **Peso del `.pck`.** El fondo (`thumb-1920-1351306.png`, 1920×1076) se importa con
  `compress/mode=1` (VRAM, con pérdida) en su `.import`. Si agregas imágenes
  grandes, haz lo mismo.
- **Fuente.** La fuente por defecto del build web no trae los glifos `← →`, por
  eso los textos de controles dicen "Flechas".
- **Costo.** CloudFront tiene 1 TB/mes de salida en la capa gratuita permanente
  y S3 cobra centavos por los 41 MB guardados. Para un proyecto de clase es
  prácticamente 0.

## Borrar todo

```sh
BUCKET=$(aws cloudformation describe-stacks --stack-name esquiva-y-recoge-web \
  --query "Stacks[0].Outputs[?OutputKey=='Bucket'].OutputValue" --output text)
aws s3 rm "s3://$BUCKET" --recursive          # la pila no puede borrar un bucket con archivos
aws cloudformation delete-stack --stack-name esquiva-y-recoge-web
aws cloudformation wait stack-delete-complete --stack-name esquiva-y-recoge-web
```

## Alternativas sin AWS

La carpeta `build/web` es un sitio estático normal: sirve en cualquier hosting
de archivos (GitHub Pages, itch.io, Netlify...) siempre que entregue el `.wasm`
con `Content-Type: application/wasm`. Para probarlo en tu máquina:

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web   # http://127.0.0.1:8000
```
