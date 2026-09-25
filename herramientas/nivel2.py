"""Genera escenas/nivel2.tscn: un segundo nivel para esquiva-y-recoge.
Reutiliza el TileSet de main.tscn (mismo atlas y colisiones) y el script main.gd."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapa import PROJ, codificar

TILE = 16
SRC = 7               # id de la fuente del TileSet (sources/7)
TOP = (2, 4)          # tile sólido de superficie / borde
FILL = [(0, 4), (0, 4), (0, 4), (0, 4), (1, 4)]  # relleno (sin colisión)
BOTTOM = 32           # fila más baja del relleno

# ---- Terreno: (col_inicio, col_fin, fila_superficie) ----
segmentos = [
    (0, 1, 20),      # muro izquierdo
    (2, 17, 24),     # inicio
    # hueco 18-25: plataforma móvil horizontal
    (26, 40, 24),
    (41, 52, 22),    # escalón +2: checkpoint 1 y pinchos
    # hueco 53-58 con un volador
    (59, 75, 22),    # perseguidor
    (76, 77, 24), (78, 79, 26), (80, 81, 28),   # bajada
    (82, 95, 28),    # zona baja: checkpoint 2
    # hueco 96-103: plataformas flotantes 97-99 (fila 26) y 101-103 (fila 24)
    (104, 118, 22),  # pinchos + volador
    # hueco 119-124: plataforma móvil vertical
    (125, 140, 18),  # meseta alta: checkpoint 3 y perseguidor
    (141, 142, 20), (143, 146, 22),             # bajada
    (147, 165, 22),  # recta final: pinchos y volador
    (166, 187, 24),  # patio del castillo
    (188, 189, 20),  # muro derecho
]
plataformas_fijas = [(97, 99, 26), (101, 103, 24)]

superficie = {}
for a, b, fila in segmentos:
    for x in range(a, b + 1):
        superficie[x] = fila

def aire(x, y):
    return x not in superficie or superficie[x] > y

cells = {}
for x, s in superficie.items():
    cells[(x, s)] = (SRC, *TOP, 0)
    for y in range(s + 1, BOTTOM + 1):
        if aire(x - 1, y) or aire(x + 1, y):
            tile = TOP
        else:
            tile = FILL[(x * 7 + y * 13) % len(FILL)]
        cells[(x, y)] = (SRC, *tile, 0)
for a, b, fila in plataformas_fijas:
    for x in range(a, b + 1):
        cells[(x, fila)] = (SRC, *TOP, 0)

# ---- Castillo (15 columnas, 10 filas) apoyado en el patio ----
C, G = 171, 24
castillo = [
    "55 .. .. .. .. .. .. 55 .. .. .. .. .. .. 55",   # G-10 torres
    "a4 .. .. .. .. .. .. a4 .. .. .. .. .. .. a4",   # G-9
    "a4 a4 a4 a4 a4 a4 a4 a4 a4 a4 a4 a4 a4 a4 a4",   # G-8 muralla
    "a4 43 43 43 43 43 43 a4 43 43 43 43 43 43 a4",   # G-7
    "a4 43 71 43 43 71 43 a4 43 71 43 43 71 43 a4",   # G-6 antorchas
    "a4 43 52 43 43 52 43 a4 43 52 43 43 52 43 a4",   # G-5 estandartes
    "a4 43 43 43 43 43 43 a4 43 43 43 43 43 43 a4",   # G-4
    "a4 43 43 43 43 43 43 a4 43 43 43 43 43 43 a4",   # G-3
    "a4 43 43 43 43 43 43 a4 43 43 43 43 43 43 a4",   # G-2
    "a4 93 43 42 43 43 43 a4 a3 b3 43 42 43 93 a4",   # G-1 puertas (a3 b3 = meta)
]
for i, fila in enumerate(castillo):
    y = G - 10 + i
    for j, celda in enumerate(fila.split()):
        if celda == "..":
            continue
        cells[(C + j, y)] = (SRC, int(celda[0], 16), int(celda[1], 16), 0)

def sup_y(col):
    return superficie[col] * TILE

def cx(col):
    return col * TILE + 8

# ---- Objetos ----
monedas = []  # (x, y)
def moneda(col, altura=14, fila=None):
    base = fila * TILE if fila is not None else sup_y(col)
    monedas.append((cx(col), base - altura))

for col in (8, 10, 12): moneda(col)
for col in (28, 30): moneda(col)
for col in (32, 34): moneda(col, 44)
moneda(44); moneda(47, 40); moneda(50)
moneda(56, 30, fila=22)
for col in (61, 63, 72, 74): moneda(col)
for col in (86, 90, 92): moneda(col)
moneda(98, fila=26); moneda(102, fila=24)
for col in (106, 112, 116): moneda(col)
for col in (129, 131, 137, 139): moneda(col)
for col in (150, 155, 162): moneda(col)
for col in (168, 169): moneda(col)

villanos = [  # (x, y, tipo, extras)
    (cx(33), sup_y(33) - 8, 0, {}),
    (55 * TILE + 16, 22 * TILE - 40, 2, {"speed": 40.0, "move_distance": 40.0, "amplitud_vuelo": 12.0}),
    (cx(68), sup_y(68) - 8, 1, {}),
    (cx(88), sup_y(88) - 8, 0, {}),
    (112 * TILE, 22 * TILE - 36, 2, {"speed": 45.0, "move_distance": 32.0, "amplitud_vuelo": 10.0}),
    (cx(134), sup_y(134) - 8, 1, {}),
    (cx(156), 22 * TILE - 40, 2, {"speed": 50.0, "move_distance": 30.0, "amplitud_vuelo": 14.0}),
    (cx(168), sup_y(168) - 8, 1, {"move_distance": 30.0}),
]
checkpoints = [(cx(42), sup_y(42) - 8), (cx(83), sup_y(83) - 8), (cx(126), sup_y(126) - 8)]
pinchos = [(46 * TILE + 16, sup_y(46) - 8), (108 * TILE + 16, sup_y(108) - 8),
           (152 * TILE + 16, sup_y(152) - 8), (158 * TILE + 16, sup_y(158) - 8)]
plataformas = [  # (x, y, desplazamiento, duracion, espera)
    (18 * TILE + 24, 24 * TILE + 8, (80, 0), 1.8, 0.4),
    (121 * TILE + 24, 22 * TILE + 8, (0, -64), 2.0, 0.6),
]
jugador = (cx(4), sup_y(4) - 14)

# ---- TileSet copiado de main.tscn ----
main_src = open(f"{PROJ}/escenas/main.tscn", encoding="utf-8").read()
ini = main_src.index('[sub_resource type="TileSetAtlasSource"')
fin = main_src.index('[node name="Main"')
tileset = main_src[ini:fin].rstrip() + "\n"

def v2(x, y):
    return f"Vector2({x:g}, {y:g})"

out = []
out.append('[gd_scene format=3]\n')
out.append('[ext_resource type="Script" path="res://escenas/main.gd" id="1_main"]')
out.append('[ext_resource type="PackedScene" uid="uid://dy8eph4mqrdqt" path="res://escenas/coin.tscn" id="2_coin"]')
out.append('[ext_resource type="PackedScene" uid="uid://cslp4malfolvi" path="res://escenas/player.tscn" id="3_player"]')
out.append('[ext_resource type="Texture2D" uid="uid://bmf1nlbpgb8h4" path="res://kenney_tiny-dungeon/Tilemap/tilemap_packed.png" id="3_jumxm"]')
out.append('[ext_resource type="PackedScene" uid="uid://cqgnlk537tub0" path="res://escenas/villian.tscn" id="4_villian"]')
out.append('[ext_resource type="PackedScene" path="res://escenas/fondo.tscn" id="5_fondo"]')
out.append('[ext_resource type="PackedScene" path="res://escenas/checkpoint.tscn" id="6_checkpoint"]')
out.append('[ext_resource type="PackedScene" path="res://escenas/pinchos.tscn" id="7_pinchos"]')
out.append('[ext_resource type="PackedScene" path="res://escenas/plataforma_movil.tscn" id="8_plataforma"]\n')
out.append(tileset)
out.append('[node name="Main" type="Node2D"]')
out.append('script = ExtResource("1_main")')
out.append('nivel_id = "nivel2"')
out.append('nombre_nivel = "Nivel 2: La fortaleza"\n')
out.append('[node name="Fondo" parent="." instance=ExtResource("5_fondo")]\n')
out.append('[node name="TileMapLayer" type="TileMapLayer" parent="."]')
out.append(f'tile_map_data = PackedByteArray("{codificar(cells)}")')
out.append('tile_set = SubResource("TileSet_dboh1")\n')
out.append('[node name="player" parent="." instance=ExtResource("3_player")]')
out.append(f'position = {v2(*jugador)}')
out.append('speed = 250.0')
out.append('jump_velocity = -300.0\n')
for i, (x, y) in enumerate(monedas):
    out.append(f'[node name="coin{i + 1}" parent="." instance=ExtResource("2_coin")]')
    out.append(f'position = {v2(x, y)}\n')
for i, (x, y, tipo, extras) in enumerate(villanos):
    out.append(f'[node name="villian{i + 1}" parent="." instance=ExtResource("4_villian")]')
    out.append(f'position = {v2(x, y)}')
    if tipo:
        out.append(f'tipo = {tipo}')
    for k, val in extras.items():
        out.append(f'{k} = {val}')
    out.append('')
for i, (x, y) in enumerate(checkpoints):
    out.append(f'[node name="Checkpoint{i + 1}" parent="." instance=ExtResource("6_checkpoint")]')
    out.append(f'position = {v2(x, y)}\n')
for i, (x, y) in enumerate(pinchos):
    out.append(f'[node name="Pinchos{i + 1}" parent="." instance=ExtResource("7_pinchos")]')
    out.append(f'position = {v2(x, y)}\n')
for i, (x, y, (dx, dy), dur, esp) in enumerate(plataformas):
    out.append(f'[node name="PlataformaMovil{i + 1}" parent="." instance=ExtResource("8_plataforma")]')
    out.append(f'position = {v2(x, y)}')
    out.append(f'desplazamiento = {v2(dx, dy)}')
    out.append(f'duracion = {dur}')
    out.append(f'espera = {esp}\n')

open(f"{PROJ}/escenas/nivel2.tscn", "w", encoding="utf-8").write("\n".join(out))
print(f"nivel2.tscn: {len(cells)} celdas, {len(monedas)} monedas ({len(monedas)*10} pts), "
      f"{len(villanos)} villanos, {len(checkpoints)} checkpoints, {len(pinchos)} pinchos, {len(plataformas)} plataformas")
print("puerta doble en celdas", (C + 8, G - 1), (C + 9, G - 1), "-> centro px", ((C + 8) * TILE + 16, (G - 1) * TILE + 8))
print("jugador", jugador)
