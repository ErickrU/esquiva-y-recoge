# Esquiva y recoge

Minijuego de plataformas 2D hecho en **Godot 4.7** (GDScript) para el curso
*Creación de Videojuegos* (UTEC). Controlas a un fantasma que recorre cada nivel
recogiendo coleccionables, esquivando villanos y trampas, hasta llegar a las
puertas del castillo del final.

![Jugando el nivel 1](docs/img/jugando.jpg)

## Jugar en línea

**https://dsdmppm8t3wom.cloudfront.net**

Versión HTML5 (S3 + CloudFront). Funciona en Chrome, Firefox, Edge y Safari de
escritorio; la primera carga baja unos 8 MB (el motor comprimido), luego queda
en caché.

## Cómo ejecutarlo

Requisitos: [Godot 4.7](https://godotengine.org/download) o superior (versión
estándar, no hace falta .NET) y `git`. Nada más: no hay dependencias ni paso de
compilación.

```sh
git clone https://github.com/ErickrU/esquiva-y-recoge.git
```

1. Abre Godot, pulsa **Importar** y elige `esquiva-y-recoge/project.godot`. La
   primera vez tarda unos segundos en importar los sprites y los sonidos (crea
   la carpeta `.godot/`, que no se versiona).
2. Pulsa **Play** (F5 / Cmd+B). La escena principal es `escenas/main.tscn`.

Para probar el nivel 2 directo sin pasarte el 1: abre `escenas/nivel2.tscn` y
usa *Ejecutar escena actual* (Cmd+R / F6).

Desde la terminal, con `godot` en el `PATH`:

```sh
godot --path esquiva-y-recoge --import     # primera vez: importa los recursos
godot --path esquiva-y-recoge              # jugar
godot --path esquiva-y-recoge -e           # abrir el editor
```

## Exportar y publicar

- **Web (HTML5).** El preset `Web` ya está en `export_presets.cfg`. Con las
  plantillas de exportación instaladas (Editor → Gestionar plantillas de
  exportación):

  ```sh
  mkdir -p build/web
  godot --headless --path . --export-release "Web" build/web/index.html
  python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web   # probar en http://127.0.0.1:8000
  ```

  Para publicarlo en tu cuenta de AWS, `herramientas/deploy_web.sh` crea la
  infraestructura (`--crear-infra`), exporta, sube e invalida la caché. Guía
  paso a paso en [`docs/DESPLIEGUE.md`](docs/DESPLIEGUE.md); `build/web` también
  sirve tal cual en GitHub Pages o itch.io.
- **Escritorio (Windows, macOS, Linux).** En el editor: Proyecto → Exportar →
  Añadir… y elige la plataforma; no necesita ninguna opción especial.

## Controles

| Acción | Teclas |
|---|---|
| Moverse | ← → o A D |
| Saltar (doble salto con rango 2) | Espacio / W / ↑ |
| Dash | Shift |
| Pausa | Esc / P |

El salto tiene *coyote time* (puedes saltar un instante después de pisar el
borde) y *jump buffer* (si pulsas justo antes de aterrizar, salta al llegar).

## Mecánicas

- **Puntos:** cada coleccionable vale 10. El HUD muestra puntos, rango,
  coleccionables (p. ej. `12 / 20`) y el tiempo.
- **Rangos (level up):** cada 100 puntos subes de rango con recompensa:
  - Rango 2: **doble salto**
  - Rango 3: **dash casi sin espera**
  - Cada rango: +10 % de velocidad
- **Villanos:** tres tipos (patrulla, perseguidor y volador). Caerles encima
  los elimina y rebotas; tocarlos de lado cuenta como muerte.
- **Peligros:** trampas de pinchos y caídas al vacío.
- **Checkpoints:** antorchas que se encienden al pasar. Al morir reapareces en
  la última conservando puntos, rango y coleccionables.
- **Meta:** la puerta del castillo se abre, el fantasma entra con una animación
  y aparece el menú final con puntuación / máxima, tiempo, muertes y récords.
- **Récords:** por nivel (mejor puntuación y mejor tiempo), guardados en
  `user://records.cfg`.
- **Menús:** pantalla de título, pausa y menú de fin de nivel, con música y
  efectos chiptune generados por código.

![Level up](docs/img/level_up.jpg)

## Niveles

| | Nivel 1 «El castillo» | Nivel 2 «La fortaleza» |
|---|---|---|
| Escena | `escenas/main.tscn` | `escenas/nivel2.tscn` |
| Coleccionables | 20 (máx. 200 pts) | 32 (máx. 320 pts) |
| Villanos | 5 (3 patrulla, 1 perseguidor, 1 volador) | 8 (2 patrulla, 3 perseguidores, 3 voladores) |
| Checkpoints | 3 | 3 |
| Pinchos | 2 | 4 |
| Plataformas móviles | 1 | 2 (una vertical) |

Mapa del nivel 1:

![Mapa del nivel 1](docs/img/mapa_nivel1.png)

Mapa del nivel 2:

![Mapa del nivel 2](docs/img/mapa_nivel2.png)

Al completar el nivel 1, el botón **Siguiente nivel** del menú final lleva al
nivel 2. El nivel 2 no tiene siguiente (el botón queda como *incoming*).

![Menú final](docs/img/menu_final.jpg)

## Estructura del proyecto

```
escenas/          escenas y scripts del juego (ver docs/ARQUITECTURA.md)
sonidos/          efectos y música (WAV generados por herramientas/sonidos.py)
kenney_tiny-dungeon/  tileset y sprites (Kenney, CC0)
herramientas/     generadores de sonidos y del nivel 2, despliegue web (Godot ignora la carpeta)
docs/             esta documentación (Godot ignora la carpeta)
export_presets.cfg    preset de exportación web
LICENSE           licencia MIT
```

- La arquitectura del código está explicada en
  [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md), incluyendo **cómo crear un
  nivel nuevo** y qué parámetros ajustar desde el Inspector.
- Los generadores de contenido (Python 3, sin dependencias) están documentados
  en [`herramientas/README.md`](herramientas/README.md): `sonidos.py` regenera
  los WAV y `nivel2.py` regenera `escenas/nivel2.tscn`.
- El despliegue web está en [`docs/DESPLIEGUE.md`](docs/DESPLIEGUE.md).

## Créditos

- **Código y diseño de niveles:** Erick Alexander Rangel Urbina.
- **Arte:** [Kenney — Tiny Dungeon](https://kenney.nl/assets/tiny-dungeon)
  (dominio público, CC0). El fondo con parallax (`thumb-1920-1351306.png`) es una
  imagen de paisaje en pixel art descargada de un sitio web de imágenes de uso
  libre; no tengo identificado al autor. Si es tuya, abre un *issue* y pongo el
  crédito o la retiro.
- **Audio:** efectos y música chiptune sintetizados con
  `herramientas/sonidos.py` (sin dependencias, WAV 16-bit).
- **Motor:** [Godot Engine](https://godotengine.org/) 4.7.

## Licencia

[MIT](LICENSE) © 2026 Erick Alexander Rangel Urbina. Puedes usar, copiar,
modificar y redistribuir el código, las escenas, los niveles y los sonidos de
este proyecto, también con fines comerciales, **siempre que conserves el aviso
de copyright y la licencia**, es decir, que digas que el original es mío.

Lo que no es mío mantiene su propia licencia y no queda cubierto por la MIT:

- `kenney_tiny-dungeon/`: Kenney, CC0 (dominio público; ver su `License.txt`).
- `thumb-1920-1351306.png`: imagen de fondo de autor no identificado (ver Créditos).
- El motor Godot, incluido en las versiones exportadas: licencia MIT de sus autores.

