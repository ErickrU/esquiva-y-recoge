# Arquitectura del código

Guía de cómo está organizado el juego: qué hace cada escena/script, cómo se
comunican y cómo extenderlo (niveles nuevos, dificultad, contenido).

## Flujo de una partida

```
Título (Jugar)
   └─> Nivel (main.gd orquesta)
        ├─ recoger coleccionables ──> puntos ──> rangos (doble salto, dash...)
        ├─ checkpoint ──> guarda posición + puntos + rango + recogidos
        ├─ morir (villano / pinchos / caída)
        │    └─> animación + pantalla oscura ──> recarga la escena
        │         └─> reaparece en el checkpoint (si hay)
        └─ puerta del castillo (meta)
             └─> animación de entrada ──> menú final (récords)
                  ├─ Volver al inicio ──> título, estadísticas a cero
                  └─ Siguiente nivel ──> nivel2.tscn
```

La pausa (Esc/P) puede entrar en cualquier momento del nivel.

## Escenas y scripts

### Nivel

| Archivo | Responsabilidad |
|---|---|
| `main.tscn` / `nivel2.tscn` | Los niveles. Ambos usan `main.gd` como script raíz. |
| `main.gd` | **El orquestador.** HUD, puntos y rangos, metas, checkpoints, perder, título, pausa, menú final, récords, transiciones y límites de cámara. |
| `fondo.tscn` / `fondo.gd` | Fondo infinito con `Parallax2D`: imagen + copia en espejo, escala tipo *cover* y repetición horizontal; vertical fijo. |

### Jugador y entidades

| Archivo | Responsabilidad |
|---|---|
| `player.tscn` / `player.gd` | Movimiento (coyote time, jump buffer, doble salto, dash), cámara con límites y sacudida, squash & stretch, polvo, animación de muerte. |
| `villian.tscn` / `villian.gd` | Villano con 3 tipos (`tipo` en el Inspector): patrulla, perseguidor y volador. Rayos para no salirse de su bloque. Muere de un pisotón. |
| `coin.tscn` / `coin.gd` | Coleccionable: pop, «+10» flotante, chispas y sonido. |
| `checkpoint.tscn` / `checkpoint.gd` | Antorcha que se enciende (luz + chispas) y registra el punto de reaparición. |
| `pinchos.tscn` / `pinchos.gd` | Trampa mortal. `ancho_tiles` configurable. |
| `plataforma_movil.tscn` / `plataforma_movil.gd` | `AnimatableBody2D` que va y viene (`desplazamiento`, `duracion`, `espera`, `ancho_tiles`). |
| `meta.tscn` / `meta.gd` | Área sobre las puertas del castillo: abre los tiles de la puerta, anima la entrada del jugador y avisa a Main. |

### Interfaz

| Archivo | Responsabilidad |
|---|---|
| `hud.tscn` / `hud.gd` | Marcador (puntos, rango, coleccionables, tiempo), mensajes grandes («¡LEVEL UP!»), avisos («Checkpoint») y pantalla de derrota. |
| `titulo.tscn` / `titulo.gd` | Pantalla de título: Jugar/Salir, controles y récord del nivel. |
| `pausa.tscn` / `pausa.gd` | Menú de pausa: continuar, reiniciar, volver al inicio, salir. |
| `menu_final.tscn` / `menu_final.gd` | Fin de nivel: puntuación / máxima, tiempo, muertes, récords y botones Volver al inicio / Siguiente nivel. |

### Utilidades (sin escena, se usan con `preload`)

| Archivo | Responsabilidad |
|---|---|
| `sfx.gd` | `Sfx.tocar("moneda")`, `Sfx.musica("musica")`, `Sfx.volumen_musica(db)`. Los reproductores viven bajo la raíz del árbol: la música sobrevive a los reinicios. |
| `controles.gd` | Registra las acciones de entrada en código (`mover_izquierda/derecha`, `saltar`, `dash`, `pausa`) con flechas y WASD. |
| `transicion.gd` | `Transicion.cambiar(callable)`: fundido a negro, ejecuta el cambio de escena y funde de vuelta. |
| `registros.gd` | Récords por nivel en `user://records.cfg`: `obtener(id)`, `guardar(id, puntos, tiempo)`. |

## Decisiones de diseño

- **Estado que sobrevive a los reinicios.** Morir recarga la escena completa
  (`reload_current_scene`), así que lo que debe persistir vive en variables
  `static` de `main.gd`: `muertes`, `tiempo_intentos_previos`, `checkpoint`
  (posición, puntos, rango, monedas recogidas y villanos eliminados) y
  `partida_iniciada`. Se limpian al volver al inicio o cambiar de nivel.
- **Comunicación entidad → nivel.** Las entidades no conocen la clase del
  nivel: llaman a `get_tree().current_scene` y comprueban `has_method(...)`
  (`recoger_coleccionable`, `perder`, `activar_checkpoint`,
  `enemigo_eliminado`). Así una moneda funciona en cualquier escena, incluso
  sin `main.gd` (cae al `add_score` clásico).
- **Menús → nivel por señales.** Título, pausa y menú final emiten señales
  (`jugar`, `continuar`, `volver_al_inicio`, `ir_al_siguiente_nivel`...) y
  `main.gd` las conecta al crearlos.
- **La meta se genera sola.** `main.gd` busca en el `TileMapLayer` los tiles de
  puerta cerrada (atlas `(10,3)` y `(11,3)`, configurable en `puertas_meta`),
  agrupa celdas contiguas y coloca una `meta.tscn` sobre cada puerta. Si mueves
  el castillo, la meta lo sigue.
- **Límites de cámara y de caída automáticos.** Se calculan del rectángulo
  usado del `TileMapLayer` (`_rect_mundo()`): la cámara no muestra vacío y el
  umbral de «has caído» se ajusta solo si editas el mapa.
- **Tiles sólidos.** En el TileSet solo `(2,4)` y `(4,4)` tienen colisión; el
  resto de tiles de tierra son relleno visual.

## Cómo crear un nivel nuevo

1. Duplica `nivel2.tscn` (o genera la base con `herramientas/nivel2.py`).
2. En el nodo raíz (script `main.gd`) ajusta en el Inspector:
   - `nivel_id`: clave del récord (p. ej. `"nivel3"`).
   - `nombre_nivel`: lo que se muestra en pantalla.
   - `siguiente_nivel`: la escena del nivel siguiente, o vacío (el botón queda
     como *incoming*).
3. Pinta el terreno en el `TileMapLayer` (usa `(2,4)`/`(4,4)` para lo sólido) y
   dibuja un castillo con su puerta doble `(10,3)+(11,3)`: la meta aparece sola.
4. Arrastra `coin.tscn`, `villian.tscn` (elige `tipo`), `checkpoint.tscn`,
   `pinchos.tscn` y `plataforma_movil.tscn` donde quieras.
5. Enlaza el nivel anterior: en su nodo raíz, `siguiente_nivel = tu escena`.

## Ajustar la dificultad (Inspector, sin código)

- **Main:** `puntos_por_rango`, `velocidad_extra_por_rango`, `margen_caida`,
  `espera_tras_perder`.
- **player:** `speed`, `jump_velocity`, `dash_speed`, `dash_cooldown`,
  `coyote_time`, `jump_buffer`, `camera_zoom`.
- **villian:** `tipo`, `speed`, `move_distance`, `rango_persecucion`,
  `factor_persecucion`, `amplitud_vuelo`, `frecuencia_vuelo`.
- **plataforma_movil:** `desplazamiento`, `duracion`, `espera`, `ancho_tiles`.

## Convenciones

- Código y nombres en español; sangría con tabuladores (estándar GDScript).
- Los scripts de utilidades exponen métodos `static` y se cargan con
  `const Sfx := preload("res://escenas/sfx.gd")`.
- `docs/` y `herramientas/` tienen `.gdignore`: Godot no los importa.
