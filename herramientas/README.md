# Herramientas (Python 3, sin dependencias)

Godot ignora esta carpeta (`.gdignore`). Se ejecutan desde cualquier sitio:

- `python3 herramientas/sonidos.py` regenera `sonidos/*.wav` (efectos y música chiptune).
- `python3 herramientas/nivel2.py` regenera `escenas/nivel2.tscn` a partir de la lista
  de segmentos, monedas, villanos, checkpoints, pinchos y plataformas del script.
- `python3 herramientas/mapa.py 0 80 5 30` dibuja en la terminal las columnas 0-80 y
  filas 5-30 del `TileMapLayer` de `escenas/main.tscn` (`##` sólido, `::` relleno).
