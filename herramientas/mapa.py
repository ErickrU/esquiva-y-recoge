"""Utilidades para leer/escribir tile_map_data de main.tscn (Godot 4, TileMapLayer)."""
import base64, os, re, struct

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TILE = 16
SOLIDOS = {(2, 4), (4, 4)}  # únicos tiles con colisión en el TileSet

def leer(path=f"{PROJ}/escenas/main.tscn"):
    src = open(path, encoding="utf-8").read()
    m = re.search(r'tile_map_data = PackedByteArray\("([^"]+)"\)', src)
    data = base64.b64decode(m.group(1))
    cells = {}
    off = 2
    while off + 12 <= len(data):
        x, y, src_id, ax, ay, alt = struct.unpack_from("<hhHHHH", data, off)
        cells[(x, y)] = (src_id, ax, ay, alt)
        off += 12
    m = re.search(r'name="TileMapLayer".*?\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)', src, re.S)
    offset = (float(m.group(1)), float(m.group(2))) if m else (0.0, 0.0)
    return src, cells, offset

def codificar(cells):
    """cells: {(x,y): (src_id, ax, ay, alt)} -> base64 de PackedByteArray"""
    out = bytearray(struct.pack("<H", 0))
    for (x, y), (s, ax, ay, alt) in sorted(cells.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        out += struct.pack("<hhHHHH", x, y, s, ax, ay, alt)
    return base64.b64encode(bytes(out)).decode()

def superficie(cells, offset, x_px):
    """y (px, mundo) del borde superior del tile sólido más alto en la columna que contiene x_px."""
    col = int((x_px - offset[0]) // TILE)
    filas = [y for (x, y), v in cells.items() if x == col and (v[1], v[2]) in SOLIDOS]
    if not filas:
        return None
    return offset[1] + min(filas) * TILE

def dibujar(cells, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        fila = []
        for x in range(x0, x1 + 1):
            v = cells.get((x, y))
            if v is None:
                fila.append(" .")
            elif (v[1], v[2]) in SOLIDOS:
                fila.append("##")
            elif (v[1], v[2]) in {(0, 4), (1, 4), (3, 4), (5, 4)}:
                fila.append("::")
            else:
                fila.append("%x%x" % (v[1], v[2]))
        print(f"{y:3d} " + "".join(fila))

if __name__ == "__main__":
    import sys
    src, cells, offset = leer()
    x0, x1, y0, y1 = map(int, sys.argv[1:5])
    print(f"offset={offset}  cols {x0}-{x1}")
    print("    " + "".join(f"{x%100:02d}" for x in range(x0, x1 + 1)))
    dibujar(cells, x0, x1, y0, y1)
