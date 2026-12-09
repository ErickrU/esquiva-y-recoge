# Herramientas

Godot ignora esta carpeta (`.gdignore`). Los scripts de Python (3.8 o superior, sin
dependencias) se ejecutan desde cualquier sitio:

- `python3 herramientas/sonidos.py` regenera `sonidos/*.wav` (efectos y música chiptune).
- `python3 herramientas/nivel2.py` regenera `escenas/nivel2.tscn` a partir de la lista
  de segmentos, monedas, villanos, checkpoints, pinchos y plataformas del script.
  El archivo sale sin `uid`: ábrelo una vez en el editor y guárdalo para que Godot se los
  vuelva a poner (el menú final del nivel 1 lo enlaza por ruta, así que funciona igual).
- `python3 herramientas/mapa.py 0 80 5 30` dibuja en la terminal las columnas 0-80 y
  filas 5-30 del `TileMapLayer` de `escenas/main.tscn` (`##` sólido, `::` relleno).
- `herramientas/deploy_web.sh` exporta el juego a HTML5 y lo publica en S3 + CloudFront
  (`--crear-infra` despliega antes `web.yaml`, la plantilla de CloudFormation con el bucket
  privado y la distribución). Necesita Godot con las plantillas web, AWS CLI v2 y `brotli`.
  Ver [`docs/DESPLIEGUE.md`](../docs/DESPLIEGUE.md).
