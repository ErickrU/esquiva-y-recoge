extends Parallax2D

# Fondo infinito.
# - Horizontal: la imagen se repite sin fin. Para que no se note la unión,
#   la segunda copia va en espejo (flip_h): el borde derecho de una coincide
#   con el borde izquierdo de la siguiente.
# - Vertical: scroll_scale.y = 0 en el Inspector, así el fondo queda fijo a
#   la pantalla y nunca se ve el borde aunque el jugador salte o caiga.
# - La imagen se escala para cubrir toda la pantalla ("cover"), sin deformarla.
#
# Para cambiar la sensación de profundidad, ajusta Scroll Scale > x en el
# Inspector: 0 = fondo totalmente fijo, 1 = se mueve igual que el suelo.

@onready var image: Sprite2D = $Imagen
@onready var mirror_image: Sprite2D = $ImagenEspejo


func _ready() -> void:
	get_viewport().size_changed.connect(fit_to_screen)
	# Diferido para que la cámara del jugador ya exista, sin importar el orden
	# de los nodos en la escena.
	fit_to_screen.call_deferred()


func fit_to_screen() -> void:
	var camera := get_viewport().get_camera_2d()
	var zoom := camera.zoom if camera else Vector2.ONE
	var viewport_size := get_viewport_rect().size
	# Área del mundo que se ve en pantalla (con zoom 4 se ve 4 veces menos).
	var visible_size := viewport_size / zoom
	# Parallax2D usa como origen la esquina de la pantalla SIN contar el zoom;
	# este es el desplazamiento hasta la esquina que realmente se ve.
	var zoom_offset := (viewport_size - visible_size) / 2.0

	# Escala "cover": el mayor factor para que la imagen cubra ancho y alto.
	var texture_size := image.texture.get_size()
	var factor := maxf(visible_size.x / texture_size.x, visible_size.y / texture_size.y)
	var image_size := texture_size * factor

	image.scale = Vector2(factor, factor)
	mirror_image.scale = image.scale

	# Centrado vertical si la imagen sobra por arriba y abajo.
	var top_left := zoom_offset + Vector2(0.0, (visible_size.y - image_size.y) / 2.0)
	image.position = top_left
	mirror_image.position = top_left + Vector2(image_size.x, 0.0)

	# Periodo de repetición: imagen + espejo. Parallax2D dibuja las copias
	# necesarias y desplaza el conjunto en bucle mientras se mueve la cámara.
	repeat_size = Vector2(image_size.x * 2.0, 0.0)
